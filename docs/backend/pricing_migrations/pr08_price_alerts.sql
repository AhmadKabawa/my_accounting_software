insert into public.settings (scope_type, setting_key, value_text)
select 'GLOBAL','MIN_MARGIN_PERCENT','0'
where not exists (select 1 from public.settings where scope_type='GLOBAL' and setting_key='MIN_MARGIN_PERCENT');

create function public.get_price_alerts(p_price_list_id bigint)
returns table(variant_id bigint, product_id bigint, sku text, alert_type text, status text,
  effective_price numeric, currency_id bigint, fixed_amount numeric, fixed_currency_id bigint,
  rule_id bigint, rule_price numeric, difference numeric, cost_base numeric, margin_percent numeric, min_margin_percent numeric)
language plpgsql stable security definer set search_path to '' as $f$
#variable_conflict use_column
declare
  v_now timestamptz := now(); v_base bigint := erp.base_currency_id(); v_list bigint;
  v_cost_ok boolean; v_min numeric := 0; v_setting text;
  r record; w record; v_has_rule boolean;
  v_eff numeric; v_price_base numeric; v_rule_price numeric; v_cost numeric; v_rule_cost numeric; v_margin numeric;
begin
  if not (erp.has_permission('pricing.manage') or erp.has_permission('costs.view')) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','غير مصرح بقراءة تنبيهات الأسعار');
  end if;
  select pl.currency_id into v_list from public.price_lists pl where pl.id = p_price_list_id and pl.is_active;
  if v_list is null then perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار غير موجودة أو غير فعالة'); end if;
  v_cost_ok := erp.has_permission('costs.view');
  v_setting := erp.get_setting('MIN_MARGIN_PERCENT');
  if v_setting ~ '^[0-9]+(\.[0-9]+)?$' then v_min := v_setting::numeric; end if;

  for r in
    select v.id as vid, v.product_id as pid, v.sku::text as sku, vp.amount as famt, vp.currency_id as fcur
      from public.product_variants v
      left join lateral (
        select p.amount, p.currency_id from public.variant_prices p
         where p.variant_id = v.id and p.price_list_id = p_price_list_id
           and (p.valid_from is null or p.valid_from <= v_now) and (p.valid_to is null or p.valid_to > v_now)
         order by p.valid_from desc nulls last, p.id desc limit 1) vp on true
     where v.is_active
     order by v.id
  loop
    variant_id := r.vid; product_id := r.pid; sku := r.sku; currency_id := v_list;
    fixed_amount := r.famt; fixed_currency_id := r.fcur; min_margin_percent := v_min;
    effective_price := null; rule_id := null; rule_price := null; difference := null; cost_base := null; margin_percent := null;
    v_eff := null; v_price_base := null; v_rule_price := null; v_cost := null;

    select * into w from erp.pick_price_rule(r.pid, p_price_list_id, v_now);
    v_has_rule := found;

    if r.famt is null and not v_has_rule then continue; end if;

    if r.famt is not null and r.fcur <> v_base then
      alert_type := 'FIXED_NON_BASE'; status := 'OK'; return next;
    end if;

    -- سعر القاعدة المحسوب بعملة القائمة
    if v_has_rule then
      begin
        v_rule_cost := erp.resolve_cost_basis(r.vid, v_now, w.cost_basis);
        if v_rule_cost is not null then
          v_rule_price := erp.round_rule_price(
            erp.rule_base_price(v_rule_cost, w.calculation_method, w.percentage) / erp.resolve_rate(v_list, null, v_now),
            v_list, v_list, w.rounding_increment);
        end if;
      exception when sqlstate 'ERP15' then v_rule_price := null;
      end;
      rule_id := w.rule_id; rule_price := v_rule_price;
    end if;

    begin
      if r.famt is not null then
        v_price_base := r.famt * erp.resolve_rate(r.fcur, null, v_now);
        v_eff := case when r.fcur = v_list then r.famt
                      else erp.round_currency(v_price_base / erp.resolve_rate(v_list, null, v_now), v_list) end;
      elsif v_rule_price is not null then
        v_eff := v_rule_price;
        v_price_base := v_rule_price * erp.resolve_rate(v_list, null, v_now);
      else
        -- قاعدة بلا سعر محسوب: إما لا تكلفة أو لا سعر صرف
        alert_type := 'CHECK_SKIPPED';
        status := case when erp.resolve_cost_basis(r.vid, v_now, w.cost_basis) is null then 'NO_COST' else 'NO_RATE' end;
        return next; continue;
      end if;
      v_cost := erp.resolve_cost_basis(r.vid, v_now, null);
    exception when sqlstate 'ERP15' then
      alert_type := 'CHECK_SKIPPED'; status := 'NO_RATE'; return next; continue;
    end;

    effective_price := v_eff;

    if r.famt is not null and v_rule_price is not null
       and abs(v_eff - v_rule_price) > erp.rounding_tolerance(v_list) then
      alert_type := 'DIFFERS_FROM_RULE'; status := 'OK'; difference := v_eff - v_rule_price; return next;
      difference := null;
    end if;

    if v_cost is null then
      alert_type := 'CHECK_SKIPPED'; status := 'NO_COST'; return next; continue;
    end if;

    v_margin := case when v_price_base > 0 then (v_price_base - v_cost) / v_price_base * 100 end;
    if v_price_base < v_cost or (v_margin is not null and v_margin < v_min) then
      alert_type := case when v_price_base < v_cost then 'BELOW_COST' else 'BELOW_MIN_MARGIN' end;
      status := 'OK';
      cost_base := case when v_cost_ok then v_cost end;
      margin_percent := case when v_cost_ok then round(v_margin, 2) end;
      return next;
    end if;
  end loop;
end $f$;
revoke all on function public.get_price_alerts(bigint) from public, anon;
grant execute on function public.get_price_alerts(bigint) to authenticated, service_role;