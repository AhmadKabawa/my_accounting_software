-- إصلاح: الوصول إلى حقل من سجل غير مُسنَد (v_w) في مسار السعر اليدوي
create or replace function erp.resolve_price_core(p_variant bigint, p_price_list bigint, p_display_currency bigint default null, p_at timestamptz default now())
returns table(amount numeric, currency_id bigint, source text, price_source text, fixed_non_base boolean,
              original_currency_id bigint, original_amount numeric)
language plpgsql stable security definer set search_path to '' as $$
declare
  v_list_cur bigint; v_prod bigint; v_amt numeric; v_cur bigint; v_src text; v_cost numeric; v_w record;
  v_psrc text; v_orig_amt numeric; v_orig_cur bigint; v_fixed boolean := false; v_base bigint := erp.base_currency_id();
  v_inc numeric := null;
begin
  select pl.currency_id into v_list_cur from public.price_lists pl where pl.id = p_price_list;
  if v_list_cur is null then perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار غير موجودة'); end if;
  select v.product_id into v_prod from public.product_variants v where v.id = p_variant;

  select vp.amount, vp.currency_id, vp.price_source into v_amt, v_cur, v_psrc
    from public.variant_prices vp
   where vp.variant_id = p_variant and vp.price_list_id = p_price_list
     and (vp.valid_from is null or vp.valid_from <= p_at) and (vp.valid_to is null or vp.valid_to > p_at)
   order by vp.valid_from desc nulls last, vp.id desc limit 1;

  if v_amt is not null then
    v_src := 'VARIANT_PRICE'; v_orig_amt := v_amt; v_orig_cur := v_cur; v_fixed := (v_cur <> v_base);
  else
    select * into v_w from erp.pick_price_rule(v_prod, p_price_list, p_at);
    if found then
      v_cost := erp.resolve_cost_basis(p_variant, p_at, v_w.cost_basis);
      if v_cost is not null then
        v_amt := erp.rule_base_price(v_cost, v_w.calculation_method, v_w.percentage) / erp.resolve_rate(v_list_cur, null, p_at);
        v_cur := v_list_cur; v_src := 'RULE:' || v_w.rule_id || ':' || v_w.calculation_method;
        v_psrc := 'rule'; v_orig_cur := v_list_cur; v_orig_amt := null; v_inc := v_w.rounding_increment;
      end if;
    end if;
  end if;

  if v_amt is null then return; end if;

  if p_display_currency is not null and p_display_currency <> v_cur then
    v_amt := v_amt * erp.resolve_rate(v_cur, null, p_at) / erp.resolve_rate(p_display_currency, null, p_at);
    v_cur := p_display_currency;
  end if;
  v_amt := erp.round_rule_price(v_amt, v_cur, v_list_cur, v_inc);

  return query select v_amt, v_cur, v_src, v_psrc, v_fixed, v_orig_cur, v_orig_amt;
end $$;

-- حارس عدم التراجع (جلسة جديدة بلا خطة مخزّنة)
do $$
declare n int;
begin
  select count(*) into n from erp.pr_baseline_resolve b
    left join lateral public.resolve_price(b.variant_id, b.price_list_id, b.display_currency_id, now()) rp on true
   where (b.amount, b.currency_id, b.source) is distinct from (rp.amount, rp.currency_id, rp.source);
  if n > 0 then raise exception 'pr06b regression: % rows differ', n; end if;
end $$;