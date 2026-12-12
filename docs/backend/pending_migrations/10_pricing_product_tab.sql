-- Product details pricing tab data contract.
-- Applied to test project mgtkjmkaydqrugvhplci as migration 20261211231811.
-- Reference SQL only; do not reapply as part of documentation sync. Runs after migration 09.
begin;

create or replace function public.get_product_pricing(
  p_product_id bigint,
  p_price_list_id bigint
)
returns table (
  variant_id bigint,
  sku text,
  color_name text,
  size_name text,
  is_active boolean,
  quantity_on_hand numeric,
  manual_price numeric,
  manual_price_id bigint,
  manual_valid_from timestamptz,
  has_future_price boolean,
  effective_price numeric,
  effective_currency_id bigint,
  price_source text,
  winning_rule_id bigint,
  winning_rule_name text,
  last_purchase_cost numeric,
  average_cost numeric,
  profit_margin numeric
)
language plpgsql
stable
security definer
set search_path to ''
as $function$
declare
  v_now timestamptz := now();
  v_list_currency bigint;
  v_can_view_cost boolean := erp.has_permission('costs.view');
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
    select
      v.id as variant_id,
      v.sku,
      pc.name as color_name,
      s.name as size_name,
      v.is_active,
      coalesce(ib.quantity_on_hand, 0)::numeric as quantity_on_hand,
      mp.id as manual_price_id,
      mp.amount as manual_price,
      mp.valid_from as manual_valid_from,
      coalesce(fp.has_future_price, false) as has_future_price,
      vc.last_purchase_cost,
      vc.average_cost
    from public.product_variants v
    left join public.product_colors pc on pc.id = v.product_color_id
    left join public.sizes s on s.id = v.size_id
    left join lateral (
      select sum(b.quantity_on_hand)::numeric as quantity_on_hand
        from public.inventory_balances b
       where b.variant_id = v.id
    ) ib on true
    left join lateral (
      select vp.id, vp.amount, vp.valid_from
        from public.variant_prices vp
       where vp.variant_id = v.id
         and vp.price_list_id = p_price_list_id
         and vp.currency_id = v_list_currency
         and (vp.valid_from is null or vp.valid_from <= v_now)
         and (vp.valid_to is null or vp.valid_to > v_now)
       order by vp.valid_from desc nulls last, vp.id desc
       limit 1
    ) mp on true
    left join lateral (
      select exists (
        select 1 from public.variant_prices future
         where future.variant_id = v.id
           and future.price_list_id = p_price_list_id
           and future.valid_from > v_now
      ) as has_future_price
    ) fp on true
    left join public.variant_costs vc on vc.variant_id = v.id
   where v.product_id = p_product_id
   order by v.id
  loop
    v_amount := null;
    v_currency := null;
    v_source := 'NONE';
    v_rule_id := null;
    v_rule_name := null;
    v_last := null;
    v_average := null;
    v_margin := null;

    begin
      select rp.amount, rp.currency_id, rp.source
        into v_amount, v_currency, v_source
        from public.resolve_price(r.variant_id, p_price_list_id, null, v_now) rp;

      if v_source = 'VARIANT_PRICE' then
        v_source := 'MANUAL';
      elsif v_source like 'RULE:%' then
        v_rule_id := nullif(split_part(v_source, ':', 2), '')::bigint;
        select pr.name into v_rule_name
          from public.price_rules pr where pr.id = v_rule_id;
        v_source := 'RULE';
      elsif v_amount is null then
        v_source := 'NONE';
      end if;
    exception
      when sqlstate 'ERP15' then
        v_amount := null;
        v_currency := v_list_currency;
        v_source := 'NO_RATE';
        v_rule_id := null;
        v_rule_name := null;
    end;

    if v_can_view_cost then
      begin
        v_last := erp.resolve_cost_basis(r.variant_id, v_now, 'last_purchase');
        v_average := erp.resolve_cost_basis(r.variant_id, v_now, 'average');
      exception
        when sqlstate 'ERP15' then
          v_last := null;
          v_average := null;
      end;
      if v_amount is not null and v_average is not null and v_amount <> 0 then
        begin
          v_cost_rate := erp.resolve_rate(v_list_currency, null, v_now);
          v_margin := ((v_amount - (v_average / v_cost_rate)) / v_amount) * 100;
        exception
          when sqlstate 'ERP15' then v_margin := null;
        end;
      end if;
    end if;

    variant_id := r.variant_id;
    sku := r.sku;
    color_name := r.color_name;
    size_name := r.size_name;
    is_active := r.is_active;
    quantity_on_hand := r.quantity_on_hand;
    manual_price := r.manual_price;
    manual_price_id := r.manual_price_id;
    manual_valid_from := r.manual_valid_from;
    has_future_price := r.has_future_price;
    effective_price := v_amount;
    effective_currency_id := v_currency;
    price_source := v_source;
    winning_rule_id := v_rule_id;
    winning_rule_name := v_rule_name;
    last_purchase_cost := v_last;
    average_cost := v_average;
    profit_margin := v_margin;
    return next;
  end loop;
end
$function$;

create or replace function public.set_variants_price(
  p_variant_ids bigint[],
  p_price_list_id bigint,
  p_amount numeric
)
returns table (updated_count integer, deleted_future_count integer)
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_currency_id bigint;
  v_now timestamptz := now();
  v_updated integer := 0;
  v_deleted integer := 0;
  v_requested integer;
  v_found integer;
begin
  perform erp.require_perm(array['pricing.manage']);

  if p_amount is null or p_amount <= 0 then
    perform erp.raise_err('ERP22','INVALID_STATE','السعر يجب أن يكون أكبر من صفر');
  end if;
  if p_variant_ids is null or cardinality(p_variant_ids) = 0 then
    perform erp.raise_err('ERP22','INVALID_STATE','يجب تحديد متغير واحد على الأقل');
  end if;
  if array_position(p_variant_ids, null) is not null then
    perform erp.raise_err('ERP22','INVALID_STATE','قائمة المتغيرات تحتوي على قيمة فارغة');
  end if;

  select pl.currency_id into v_currency_id
    from public.price_lists pl
   where pl.id = p_price_list_id and pl.is_active
   for update;
  if v_currency_id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار غير موجودة أو غير فعالة');
  end if;

  select count(distinct x), count(distinct v.id)
    into v_requested, v_found
    from unnest(p_variant_ids) x
    left join public.product_variants v on v.id = x;
  if v_requested = 0 or v_found <> v_requested then
    perform erp.raise_err('ERP22','INVALID_STATE','يوجد متغير غير موجود ضمن التحديد');
  end if;

  perform 1
    from public.product_variants v
   where v.id = any(p_variant_ids)
   order by v.id
   for update;

  delete from public.variant_prices vp
   where vp.price_list_id = p_price_list_id
     and vp.variant_id = any(p_variant_ids)
     and vp.valid_from > v_now;
  get diagnostics v_deleted = row_count;

  update public.variant_prices vp
     set valid_to = v_now
   where vp.price_list_id = p_price_list_id
     and vp.variant_id = any(p_variant_ids)
     and (vp.valid_from is null or vp.valid_from <= v_now)
     and (vp.valid_to is null or vp.valid_to > v_now);

  insert into public.variant_prices (variant_id, price_list_id, currency_id, amount, valid_from)
  select distinct v.id, p_price_list_id, v_currency_id, p_amount, v_now
    from public.product_variants v
   where v.id = any(p_variant_ids);
  get diagnostics v_updated = row_count;

  updated_count := v_updated;
  deleted_future_count := v_deleted;
  return next;
end
$function$;

create or replace function public.clear_variants_price(
  p_variant_ids bigint[],
  p_price_list_id bigint
)
returns table (closed_count integer, deleted_future_count integer)
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_now timestamptz := now();
  v_closed integer := 0;
  v_deleted integer := 0;
  v_requested integer;
  v_found integer;
begin
  perform erp.require_perm(array['pricing.manage']);
  if p_variant_ids is null or cardinality(p_variant_ids) = 0 then
    perform erp.raise_err('ERP22','INVALID_STATE','يجب تحديد متغير واحد على الأقل');
  end if;
  if array_position(p_variant_ids, null) is not null then
    perform erp.raise_err('ERP22','INVALID_STATE','قائمة المتغيرات تحتوي على قيمة فارغة');
  end if;
  if not exists (select 1 from public.price_lists pl where pl.id = p_price_list_id) then
    perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار غير موجودة');
  end if;

  select count(distinct x), count(distinct v.id)
    into v_requested, v_found
    from unnest(p_variant_ids) x
    left join public.product_variants v on v.id = x;
  if v_requested = 0 or v_found <> v_requested then
    perform erp.raise_err('ERP22','INVALID_STATE','يوجد متغير غير موجود ضمن التحديد');
  end if;

  perform 1 from public.product_variants v
   where v.id = any(p_variant_ids) order by v.id for update;

  delete from public.variant_prices vp
   where vp.price_list_id = p_price_list_id
     and vp.variant_id = any(p_variant_ids)
     and vp.valid_from > v_now;
  get diagnostics v_deleted = row_count;

  update public.variant_prices vp
     set valid_to = v_now
   where vp.price_list_id = p_price_list_id
     and vp.variant_id = any(p_variant_ids)
     and (vp.valid_from is null or vp.valid_from <= v_now)
     and (vp.valid_to is null or vp.valid_to > v_now);
  get diagnostics v_closed = row_count;

  closed_count := v_closed;
  deleted_future_count := v_deleted;
  return next;
end
$function$;

-- Preview mirrors set_variant_cost's valuation calculation exactly. p_new_cost is
-- interpreted in base currency because this RPC intentionally has no currency arg.
create or replace function public.preview_cost_change(
  p_variant_ids bigint[],
  p_new_cost numeric
)
returns table (
  variant_id bigint,
  quantity_on_hand numeric,
  old_average_cost numeric,
  new_average_cost numeric,
  valuation_delta numeric
)
language plpgsql
stable
security definer
set search_path to ''
as $function$
declare
  v_old_avg numeric;
  v_new numeric;
  v_qty numeric;
  v_delta numeric;
  v_variant_id bigint;
begin
  perform erp.require_perm(array['costs.manage']);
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

    quantity_on_hand := v_qty;
    old_average_cost := v_old_avg;
    new_average_cost := v_new;
    valuation_delta := v_delta;
    variant_id := v_variant_id;
    return next;
  end loop;
end
$function$;

revoke all on function public.get_product_pricing(bigint,bigint) from public, anon;
revoke all on function public.set_variants_price(bigint[],bigint,numeric) from public, anon;
revoke all on function public.clear_variants_price(bigint[],bigint) from public, anon;
revoke all on function public.preview_cost_change(bigint[],numeric) from public, anon;
grant execute on function public.get_product_pricing(bigint,bigint) to authenticated, service_role;
grant execute on function public.set_variants_price(bigint[],bigint,numeric) to authenticated, service_role;
grant execute on function public.clear_variants_price(bigint[],bigint) to authenticated, service_role;
grant execute on function public.preview_cost_change(bigint[],numeric) to authenticated, service_role;

commit;
