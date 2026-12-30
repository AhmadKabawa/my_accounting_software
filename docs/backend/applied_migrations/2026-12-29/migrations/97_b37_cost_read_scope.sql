-- B-37: cost read authorization and warehouse-scoped cost previews/mutations.
do $baseline$ begin
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.get_product_pricing(bigint,bigint)'::regprocedure)='4dc178e45e81d8b6c965f707982c2826', 'Unexpected baseline: public.get_product_pricing(bigint,bigint)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.get_product_rule_pricing(bigint,bigint)'::regprocedure)='f2811dab218503862da2935e31ac98be', 'Unexpected baseline: public.get_product_rule_pricing(bigint,bigint)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.preview_cost_change(bigint[],numeric)'::regprocedure)='e922f1c95ce34a66c96f64ab813b5ed9', 'Unexpected baseline: public.preview_cost_change(bigint[],numeric)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.preview_variants_cost(bigint[],numeric,bigint)'::regprocedure)='fcf1f737ab4c1b00a892b89293685060', 'Unexpected baseline: public.preview_variants_cost(bigint[],numeric,bigint)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.resolve_cost(bigint,timestamp with time zone)'::regprocedure)='d46dc996b5c6df2c56906319aec3ed44', 'Unexpected baseline: public.resolve_cost(bigint,timestamp with time zone)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='erp.set_variant_cost_fx(bigint,numeric,bigint,text,numeric,text,text)'::regprocedure)='5f65ef9109c4551575a25991e73e6d59', 'Unexpected baseline: erp.set_variant_cost_fx(bigint,numeric,bigint,text,numeric,text,text)';
end $baseline$;
CREATE OR REPLACE FUNCTION public.get_product_pricing(p_product_id bigint, p_price_list_id bigint)
 RETURNS TABLE(variant_id bigint, sku text, color_name text, size_name text, is_active boolean, quantity_on_hand numeric, manual_price numeric, manual_price_id bigint, manual_valid_from timestamp with time zone, has_future_price boolean, effective_price numeric, effective_currency_id bigint, price_source text, winning_rule_id bigint, winning_rule_name text, last_purchase_cost numeric, average_cost numeric, profit_margin numeric)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_now timestamptz := now();
  v_list_currency bigint;
  v_can_view_cost boolean := erp.has_permission('costs.view');
  v_can_view_rule_details boolean := erp.has_permission('pricing.manage') or erp.has_permission('costs.view');
  v_can_view_stock boolean := erp.has_permission('inventory.view');
  r record;
  v_amount numeric;
  v_currency bigint;
  v_source text;
  v_rule_id bigint;
  v_rule_name text;
  v_last numeric;
  v_average numeric;
  v_margin numeric;
  v_cost_rate numeric;
begin
  if not (erp.has_permission('catalog.manage') or erp.has_permission('pricing.manage') or erp.has_permission('costs.view')) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','غير مصرح بقراءة بيانات تسعير المنتج');
  end if;
  if not exists (select 1 from public.products p where p.id = p_product_id) then
    perform erp.raise_err('ERP22','INVALID_STATE','المنتج غير موجود');
  end if;

  select pl.currency_id into v_list_currency
    from public.price_lists pl
   where pl.id = p_price_list_id and pl.is_active;
  if v_list_currency is null then
    perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار غير موجودة أو غير فعالة');
  end if;

  for r in
    select v.id as variant_id, v.sku, pc.name as color_name, s.name as size_name,
      v.is_active, coalesce(ib.quantity_on_hand, 0)::numeric as quantity_on_hand,
      mp.id as manual_price_id, mp.amount as manual_price, mp.currency_id as manual_currency_id, mp.valid_from as manual_valid_from,
      coalesce(fp.has_future_price, false) as has_future_price,
      vc.last_purchase_cost, vc.average_cost
    from public.product_variants v
    left join public.product_colors pc on pc.id = v.product_color_id
    left join public.sizes s on s.id = v.size_id
    left join lateral (
      select sum(b.quantity_on_hand)::numeric as quantity_on_hand
        from public.inventory_balances b where b.variant_id = v.id
          and erp.can_access_warehouse(b.warehouse_id,false)
    ) ib on true
    left join lateral (
      select vp.id, vp.amount, vp.valid_from, vp.currency_id
        from public.variant_prices vp
       where vp.variant_id = v.id and vp.price_list_id = p_price_list_id
         and (vp.valid_from is null or vp.valid_from <= v_now)
         and (vp.valid_to is null or vp.valid_to > v_now)
       order by vp.valid_from desc nulls last, vp.id desc limit 1
    ) mp on true
    left join lateral (
      select exists (
        select 1 from public.variant_prices future
         where future.variant_id = v.id and future.price_list_id = p_price_list_id
           and future.valid_from > v_now
      ) as has_future_price
    ) fp on true
    left join public.variant_costs vc on vc.variant_id = v.id
    where v.product_id = p_product_id
    order by v.id
  loop
    v_amount := null; v_currency := null; v_source := 'NONE';
    v_rule_id := null; v_rule_name := null;
    v_last := null; v_average := null; v_margin := null;

    begin
      select rp.amount, rp.currency_id, rp.source
        into v_amount, v_currency, v_source
        from public.resolve_price(r.variant_id, p_price_list_id, null, v_now) rp;
      if v_source = 'VARIANT_PRICE' then
        v_source := 'MANUAL';
      elsif v_source like 'RULE:%' then
        v_rule_id := nullif(split_part(v_source, ':', 2), '')::bigint;
        if v_can_view_rule_details then
          select pr.name into v_rule_name from public.price_rules pr where pr.id = v_rule_id;
        else
          v_rule_id := null;
          v_rule_name := null;
        end if;
        v_source := 'RULE';
      elsif v_amount is null then
        v_source := 'NONE';
      end if;
    exception when sqlstate 'ERP15' then
      v_amount := null; v_currency := v_list_currency; v_source := 'NO_RATE';
      v_rule_id := null; v_rule_name := null;
    end;

    if v_can_view_cost then
      begin
        v_last := erp.resolve_cost_basis(r.variant_id, v_now, 'last_purchase');
        v_average := erp.resolve_cost_basis(r.variant_id, v_now, 'average');
      exception when sqlstate 'ERP15' then
        v_last := null; v_average := null;
      end;
      if v_amount is not null and v_average is not null and v_amount <> 0 then
        begin
          v_cost_rate := erp.resolve_rate(v_list_currency, null, v_now);
          v_margin := ((v_amount - (v_average / v_cost_rate)) / v_amount) * 100;
        exception when sqlstate 'ERP15' then v_margin := null;
        end;
      end if;
    end if;

    variant_id := r.variant_id; sku := r.sku; color_name := r.color_name;
    size_name := r.size_name; is_active := r.is_active;
    quantity_on_hand := case when v_can_view_stock then r.quantity_on_hand else null end;
    manual_price := r.manual_price;
    if r.manual_price is not null and r.manual_currency_id <> v_list_currency then
      begin
        manual_price := erp.round_currency(r.manual_price * erp.resolve_rate(r.manual_currency_id, null, v_now)
                        / erp.resolve_rate(v_list_currency, null, v_now), v_list_currency);
      exception when sqlstate 'ERP15' then manual_price := null;
      end;
    end if;
    manual_price_id := r.manual_price_id;
    manual_valid_from := r.manual_valid_from; has_future_price := r.has_future_price;
    effective_price := v_amount; effective_currency_id := v_currency;
    price_source := v_source; winning_rule_id := v_rule_id; winning_rule_name := v_rule_name;
    last_purchase_cost := v_last; average_cost := v_average; profit_margin := v_margin;
    return next;
  end loop;
end
$function$;

CREATE OR REPLACE FUNCTION public.get_product_rule_pricing(p_product_id bigint, p_price_list_id bigint)
 RETURNS TABLE(variant_id bigint, rule_id bigint, rule_name text, rule_method text, rule_percentage numeric, rule_cost_basis text, base_cost numeric, rule_price numeric, rule_status text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_now timestamptz := now();
  v_currency_id bigint;
  v_can_view_details boolean := erp.has_permission('pricing.manage') or erp.has_permission('costs.view');
  v_rule record;
  v_cost numeric; v_rate numeric; v_raw_price numeric;
  r record;
begin
  if not (erp.has_permission('catalog.manage') or erp.has_permission('pricing.manage') or erp.has_permission('costs.view')) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','غير مصرح بقراءة أسعار القواعد');
  end if;
  if not exists (select 1 from public.products p where p.id = p_product_id) then
    perform erp.raise_err('ERP22','INVALID_STATE','المنتج غير موجود');
  end if;

  select pl.currency_id into v_currency_id
    from public.price_lists pl where pl.id = p_price_list_id and pl.is_active;
  if v_currency_id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار غير موجودة أو غير فعالة');
  end if;

  select w.* into v_rule from erp.pick_price_rule(p_product_id, p_price_list_id, v_now) w;

  for r in select v.id as id from public.product_variants v where v.product_id = p_product_id order by v.id
  loop
    variant_id := r.id; rule_id := null; rule_name := null; rule_method := null; rule_percentage := null;
    rule_cost_basis := null; base_cost := null; rule_price := null;

    if v_rule.rule_id is null then
      rule_status := 'NO_RULE'; return next; continue;
    end if;

    rule_id := v_rule.rule_id;
    rule_name := v_rule.rule_name;
    rule_method := v_rule.calculation_method;
    rule_percentage := case when v_can_view_details then v_rule.percentage else null end;
    rule_cost_basis := case when v_can_view_details then v_rule.cost_basis else null end;

    begin
      v_cost := erp.resolve_cost_basis(r.id, v_now, v_rule.cost_basis);
    exception when sqlstate 'ERP15' then v_cost := null;
    end;
    if v_cost is null then
      rule_status := 'NO_COST'; return next; continue;
    end if;

    base_cost := case when erp.has_permission('costs.view') then v_cost else null end;
    begin
      v_rate := erp.resolve_rate(v_currency_id, null, v_now);
    exception when sqlstate 'ERP15' then
      rule_status := 'NO_RATE'; return next; continue;
    end;
    if v_rate is null or v_rate = 0 then
      rule_status := 'NO_RATE'; return next; continue;
    end if;

    v_raw_price := erp.rule_base_price(v_cost, v_rule.calculation_method, v_rule.percentage) / v_rate;
    rule_price := erp.round_rule_price(v_raw_price, v_currency_id, v_currency_id, v_rule.rounding_increment);
    rule_status := 'OK';
    return next;
  end loop;
end $function$;

CREATE OR REPLACE FUNCTION public.preview_cost_change(p_variant_ids bigint[], p_new_cost numeric)
 RETURNS TABLE(variant_id bigint, quantity_on_hand numeric, old_average_cost numeric, new_average_cost numeric, valuation_delta numeric)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_variant_id bigint;
  v_old_avg numeric;
  v_new numeric;
  v_qty numeric;
  v_delta numeric;
begin
  perform erp.require_perm(array['costs.manage']);
  perform erp.require_perm(array['costs.view']);
  if p_new_cost is null or p_new_cost < 0 then
    perform erp.raise_err('ERP22','INVALID_STATE','التكلفة غير صالحة');
  end if;
  if p_variant_ids is null or cardinality(p_variant_ids) = 0 then
    perform erp.raise_err('ERP22','INVALID_STATE','يجب تحديد متغير واحد على الأقل');
  end if;
  if array_position(p_variant_ids, null) is not null then
    perform erp.raise_err('ERP22','INVALID_STATE','قائمة المتغيرات تحتوي على قيمة فارغة');
  end if;
  if (select count(distinct x) from unnest(p_variant_ids) x) <>
     (select count(distinct v.id) from public.product_variants v where v.id = any(p_variant_ids)) then
    perform erp.raise_err('ERP22','INVALID_STATE','يوجد متغير غير موجود ضمن التحديد');
  end if;

  if auth.uid() is not null and exists (
    select 1 from public.inventory_balances b
    where b.variant_id=any(p_variant_ids) and b.quantity_on_hand<>0
      and not erp.can_access_warehouse(b.warehouse_id,false)
  ) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Cost preview requires access to all affected warehouses');
  end if;

  for v_variant_id in
    select distinct v.id from public.product_variants v
     where v.id = any(p_variant_ids) order by v.id
  loop
    v_old_avg := erp.variant_cost_base(v_variant_id);
    v_new := round(p_new_cost * erp.resolve_rate(erp.base_currency_id(), null, now()), 4);

    select coalesce(sum(b.quantity_on_hand), 0)::numeric
      into v_qty
      from public.inventory_balances b
     where b.variant_id = v_variant_id;

    v_delta := null;
    if v_old_avg is not null and v_new <> v_old_avg then
      select coalesce(sum(round((v_new - v_old_avg) * q.qty, 4)), 0)::numeric
        into v_delta
        from (
          select w.branch_id, sum(ib.quantity_on_hand) as qty
            from public.inventory_balances ib
            join public.warehouses w on w.id = ib.warehouse_id
           where ib.variant_id = v_variant_id
             and ib.quantity_on_hand > 0
           group by w.branch_id
        ) q;
      if v_delta = 0 then v_delta := 0; end if;
    elsif v_old_avg is not null then
      v_delta := 0;
    end if;

    variant_id := v_variant_id;
    quantity_on_hand := v_qty;
    old_average_cost := v_old_avg;
    new_average_cost := v_new;
    valuation_delta := v_delta;
    return next;
  end loop;
end
$function$;

CREATE OR REPLACE FUNCTION public.preview_variants_cost(p_variant_ids bigint[], p_cost numeric, p_currency bigint)
 RETURNS TABLE(variant_id bigint, quantity_on_hand numeric, old_average_cost numeric, new_average_cost numeric, valuation_delta numeric, base_currency_id bigint, exchange_rate numeric, rate_date timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_ids bigint[];
  v_count integer;
  v_products integer;
  v_base bigint;
  v_rate numeric;
  v_rate_date timestamptz;
  v_new numeric;
begin
  if auth.uid() is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Login required');
  end if;
  perform erp.require_perm(array['costs.manage']);
  perform erp.require_perm(array['costs.view']);
  if p_variant_ids is null or cardinality(p_variant_ids)=0 or cardinality(p_variant_ids)>500
     or array_position(p_variant_ids,null) is not null or p_cost is null or p_cost<0 then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid cost preview');
  end if;
  select array_agg(distinct x.id order by x.id) into v_ids from unnest(p_variant_ids) x(id);
  select count(*), count(distinct v.product_id) into v_count, v_products
  from public.product_variants v where v.id=any(v_ids);
  if v_count<>cardinality(v_ids) or v_products<>1
     or not exists(select 1 from public.currencies c where c.id=p_currency and c.is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid variant or currency in cost preview');
  end if;
  if auth.uid() is not null and exists (
    select 1 from public.inventory_balances b
    where b.variant_id=any(p_variant_ids) and b.quantity_on_hand<>0
      and not erp.can_access_warehouse(b.warehouse_id,false)
  ) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Cost preview requires access to all affected warehouses');
  end if;

  -- erp.period_for may create a missing fiscal year (a write), so only test existing periods.
  -- A missing period is created OPEN by the execution path, so it is not an error here.
  if exists(select 1 from public.fiscal_periods f
            where current_date between f.start_date and f.end_date and f.status<>'OPEN') then
    perform erp.raise_err('ERP08','PERIOD_CLOSED','Accounting period closed');
  end if;

  v_base := erp.base_currency_id();
  v_rate := erp.resolve_rate(p_currency, null, now());  -- raises ERP15
  if p_currency <> v_base then
    select e.rate_date into v_rate_date
    from public.exchange_rates e
    where e.is_approved and e.rate_date<=now()
      and ((e.from_currency_id=p_currency and e.to_currency_id=v_base)
        or (e.from_currency_id=v_base and e.to_currency_id=p_currency))
    order by e.rate_date desc limit 1;
  end if;
  v_new := round(p_cost * v_rate, 4);

  return query
  with facts as (
    select i.id,
      erp.variant_cost_base(i.id) as old_avg,
      coalesce((select sum(b.quantity_on_hand) from public.inventory_balances b
                where b.variant_id=i.id),0)::numeric as qty
    from unnest(v_ids) i(id)
  )
  select f.id, f.qty, f.old_avg, v_new,
    case
      when f.old_avg is null then null::numeric
      when v_new = f.old_avg then 0::numeric
      else coalesce((
        select sum(round((v_new - f.old_avg) * q.qty, 4))
        from (select sum(ib.quantity_on_hand) as qty
              from public.inventory_balances ib
              join public.warehouses w on w.id=ib.warehouse_id
              where ib.variant_id=f.id and ib.quantity_on_hand>0
              group by w.branch_id) q), 0)::numeric
    end,
    v_base, v_rate, v_rate_date
  from facts f order by f.id;
end $function$;

CREATE OR REPLACE FUNCTION public.resolve_cost(p_variant bigint, p_at timestamp with time zone DEFAULT now())
 RETURNS numeric
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  perform erp.require_perm(array['costs.view']);
  return erp.resolve_cost_basis(p_variant, p_at, null);
end $function$;

CREATE OR REPLACE FUNCTION erp.set_variant_cost_fx(p_variant bigint, p_cost numeric, p_currency bigint, p_reason text, p_fx_quote numeric, p_fx_side text, p_fx_reason text)
 RETURNS numeric
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_old numeric; v_old_avg numeric; v_new numeric; v_adj bigint;
  r record; v_amt numeric; v_lines jsonb;
  v_at timestamptz := now(); v_ref jsonb; v_quote numeric; v_side text; v_book numeric; v_choice jsonb;
begin
  perform erp.require_perm(array['costs.manage']);
  if p_cost is null or p_cost < 0 then perform erp.raise_err('ERP22','INVALID_STATE','التكلفة غير صالحة'); end if;
  if p_reason is null or length(trim(p_reason)) = 0 then perform erp.raise_err('ERP22','INVALID_STATE','يجب كتابة سبب تعديل التكلفة'); end if;

  -- A global cost mutation must not silently revalue an inaccessible warehouse.
  if auth.uid() is not null and exists (
    select 1 from public.inventory_balances b where b.variant_id=p_variant
      and b.quantity_on_hand<>0 and not erp.can_access_warehouse(b.warehouse_id,true)
  ) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Cost change requires operation access to all affected warehouses');
  end if;
  -- Internal write path may read old cost, but never returns it to the caller.
  v_old     := erp.resolve_cost_basis(p_variant,v_at,null);
  v_old_avg := erp.variant_cost_base(p_variant);
  v_ref:=erp.fx_operation_rates(p_currency,'COST_PURCHASE',v_at,null);
  v_choice:=erp.fx_select_operation_rate(v_ref,p_fx_side,p_fx_quote,p_fx_reason);
  v_side:=v_choice->>'side';
  v_quote:=(v_choice->>'quote')::numeric;
  v_book:=(v_ref->>'book_quote')::numeric;
  v_new:=round(p_cost/v_quote,4);

  insert into public.variant_costs (variant_id, currency_id, average_cost)
  values (p_variant, erp.base_currency_id(), v_new)
  on conflict (variant_id) do update
     set currency_id = excluded.currency_id,
         average_cost = excluded.average_cost;

  insert into public.cost_adjustments (target_type, target_id, old_cost_base, new_cost_base, input_cost, input_currency_id, reason, fx_quote, fx_side, fx_rate_id, fx_at, fx_reason, fx_book_quote, fx_manual_by, fx_reference_quote)
  values ('VARIANT', p_variant, v_old, v_new, p_cost, p_currency, p_reason, v_quote, v_side, (v_ref->>'rate_id')::bigint, v_at, v_choice->>'reason', v_book,
    case when v_side='MANUAL' then auth.uid() end,
    case when v_side='MANUAL' then (v_ref->>'quote')::numeric end)
  returning id into v_adj;

  -- إعادة تقييم المخزون الموجود: فقط إن كان للمتغير متوسط سابق (وإلا لا قاعدة لحساب الفرق)
  if v_old_avg is not null and v_new <> v_old_avg then
    for r in
      select w.branch_id, sum(ib.quantity_on_hand) as qty
        from public.inventory_balances ib
        join public.warehouses w on w.id = ib.warehouse_id
       where ib.variant_id = p_variant and ib.quantity_on_hand > 0
       group by w.branch_id
    loop
      v_amt := round((v_new - v_old_avg) * r.qty, 4);
      continue when v_amt = 0;
      if v_amt > 0 then
        v_lines := jsonb_build_array(
          jsonb_build_object('acct', erp.gl('INVENTORY', r.branch_id), 'd', v_amt, 'desc', 'إعادة تقييم مخزون'),
          jsonb_build_object('acct', erp.gl('INVENTORY_ADJUSTMENT', r.branch_id), 'c', v_amt, 'desc', 'فرق إعادة تقييم', 'plug', true));
      else
        v_lines := jsonb_build_array(
          jsonb_build_object('acct', erp.gl('INVENTORY_ADJUSTMENT', r.branch_id), 'd', -v_amt, 'desc', 'فرق إعادة تقييم'),
          jsonb_build_object('acct', erp.gl('INVENTORY', r.branch_id), 'c', -v_amt, 'desc', 'إعادة تقييم مخزون', 'plug', true));
      end if;
      perform erp.post_journal(current_date, r.branch_id,
        'إعادة تقييم تكلفة متغير ' || p_variant || ' - ' || p_reason, 'COST_ADJUSTMENT', v_adj, v_lines);
    end loop;
  end if;

  return v_new;
end $function$;
notify pgrst, 'reload schema';
