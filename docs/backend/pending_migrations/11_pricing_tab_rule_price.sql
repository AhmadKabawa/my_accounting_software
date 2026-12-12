-- Product rule-price preview and applicable-rule diagnostics.
-- PENDING ONLY: apply after 10_pricing_product_tab.sql. Do not execute here.
begin;

create or replace function public.get_product_applicable_rules(
  p_product_id bigint,
  p_price_list_id bigint
)
returns table (
  rule_id bigint,
  rule_name text,
  rule_method text,
  rule_percentage numeric,
  priority integer,
  rank bigint,
  is_winning boolean,
  scope_type text,
  rule_cost_basis text
)
language plpgsql
stable
security definer
set search_path to ''
as $function$
begin
  if not (erp.has_permission('pricing.manage') or erp.has_permission('costs.view')) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','غير مصرح بقراءة قواعد التسعير');
  end if;
  if not exists (select 1 from public.products p where p.id = p_product_id) then
    perform erp.raise_err('ERP22','INVALID_STATE','المنتج غير موجود');
  end if;
  if not exists (select 1 from public.price_lists pl where pl.id = p_price_list_id and pl.is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار غير موجودة أو غير فعالة');
  end if;

  return query
  with product_data as (
    select p.id, p.brand_id, p.product_type_id
      from public.products p
     where p.id = p_product_id
  ), candidates as (
    select
      pr.id,
      pr.name,
      pr.calculation_method,
      pr.percentage,
      pr.priority,
      pr.cost_basis,
      case
        when pr.product_id = p.id then 'product'
        when pr.category_id is not null and exists (
          select 1 from public.product_categories pc
           where pc.product_id = p.id and pc.category_id = pr.category_id
        ) then 'category'
        when pr.brand_id is not null and pr.brand_id = p.brand_id then 'brand'
        when pr.product_type_id is not null and pr.product_type_id = p.product_type_id then 'product_type'
        else 'global'
      end as matched_scope,
      case
        when pr.product_id = p.id then 1
        when pr.category_id is not null and exists (
          select 1 from public.product_categories pc
           where pc.product_id = p.id and pc.category_id = pr.category_id
        ) then 2
        when pr.brand_id is not null and pr.brand_id = p.brand_id then 3
        when pr.product_type_id is not null and pr.product_type_id = p.product_type_id then 4
        else 5
      end as specificity
    from public.price_rules pr
    cross join product_data p
    where pr.is_active
      and pr.calculation_method in ('markup','margin')
      and (pr.price_list_id is null or pr.price_list_id = p_price_list_id)
      and (
        pr.product_id = p.id
        or (pr.category_id is not null and exists (
          select 1 from public.product_categories pc
           where pc.product_id = p.id and pc.category_id = pr.category_id
        ))
        or (pr.brand_id is not null and pr.brand_id = p.brand_id)
        or (pr.product_type_id is not null and pr.product_type_id = p.product_type_id)
        or (pr.product_id is null and pr.category_id is null
            and pr.brand_id is null and pr.product_type_id is null)
      )
  ), ranked as (
    select c.*, row_number() over (
      order by c.priority asc, c.specificity asc, c.id asc
    ) as rule_rank
    from candidates c
  )
  select r.id, r.name, r.calculation_method, r.percentage,
         r.priority, r.rule_rank, (r.rule_rank = 1),
         r.matched_scope, r.cost_basis
    from ranked r
   order by r.rule_rank;
end
$function$;

create or replace function public.get_product_rule_pricing(
  p_product_id bigint,
  p_price_list_id bigint
)
returns table (
  variant_id bigint,
  rule_id bigint,
  rule_name text,
  rule_method text,
  rule_percentage numeric,
  rule_cost_basis text,
  base_cost numeric,
  rule_price numeric,
  rule_status text
)
language plpgsql
stable
security definer
set search_path to ''
as $function$
declare
  v_now timestamptz := now();
  v_currency_id bigint;
  v_decimals integer;
  v_increment numeric;
  v_can_view_details boolean :=
    erp.has_permission('pricing.manage') or erp.has_permission('costs.view');
  v_rule record;
  v_cost numeric;
  v_rate numeric;
  v_raw_price numeric;
  v_rounded_price numeric;
  r record;
begin
  if not (erp.has_permission('catalog.manage') or erp.has_permission('pricing.manage') or erp.has_permission('costs.view')) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','غير مصرح بقراءة أسعار القواعد');
  end if;
  if not exists (select 1 from public.products p where p.id = p_product_id) then
    perform erp.raise_err('ERP22','INVALID_STATE','المنتج غير موجود');
  end if;

  select pl.currency_id, c.decimal_places, c.rounding_increment
    into v_currency_id, v_decimals, v_increment
    from public.price_lists pl
    join public.currencies c on c.id = pl.currency_id
   where pl.id = p_price_list_id and pl.is_active;
  if v_currency_id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار غير موجودة أو غير فعالة');
  end if;

  -- Resolve the winning rule inline: this RPC is readable by every
  -- catalog reader, while the detailed applicable-rule list remains limited
  -- to pricing.manage / costs.view.
  select
    pr.id as rule_id,
    pr.name as rule_name,
    pr.calculation_method as rule_method,
    pr.percentage as rule_percentage,
    pr.cost_basis as rule_cost_basis
    into v_rule
    from public.price_rules pr
    join public.products p on p.id = p_product_id
   where pr.is_active
     and pr.calculation_method in ('markup','margin')
     and (pr.price_list_id is null or pr.price_list_id = p_price_list_id)
     and (
       pr.product_id = p.id
       or (pr.category_id is not null and exists (
         select 1 from public.product_categories pc
          where pc.product_id = p.id and pc.category_id = pr.category_id
       ))
       or (pr.brand_id is not null and pr.brand_id = p.brand_id)
       or (pr.product_type_id is not null and pr.product_type_id = p.product_type_id)
       or (pr.product_id is null and pr.category_id is null
           and pr.brand_id is null and pr.product_type_id is null)
     )
   order by pr.priority asc,
     case
       when pr.product_id = p.id then 1
       when pr.category_id is not null and exists (
         select 1 from public.product_categories pc
          where pc.product_id = p.id and pc.category_id = pr.category_id
       ) then 2
       when pr.brand_id is not null and pr.brand_id = p.brand_id then 3
       when pr.product_type_id is not null and pr.product_type_id = p.product_type_id then 4
       else 5
     end asc,
     pr.id asc
   limit 1;

  for r in
    select v.id as id
      from public.product_variants v
     where v.product_id = p_product_id
     order by v.id
  loop
    variant_id := r.id;
    rule_id := null;
    rule_name := null;
    rule_method := null;
    rule_percentage := null;
    rule_cost_basis := null;
    base_cost := null;
    rule_price := null;

    if v_rule.rule_id is null then
      rule_status := 'NO_RULE';
      return next;
      continue;
    end if;

    rule_id := v_rule.rule_id;
    rule_name := v_rule.rule_name;
    rule_method := v_rule.rule_method;
    rule_percentage := case when v_can_view_details then v_rule.rule_percentage else null end;
    rule_cost_basis := case when v_can_view_details then v_rule.rule_cost_basis else null end;

    begin
      v_cost := erp.resolve_cost_basis(r.id, v_now, v_rule.rule_cost_basis);
    exception
      when sqlstate 'ERP15' then v_cost := null;
    end;
    if v_cost is null then
      rule_status := 'NO_COST';
      return next;
      continue;
    end if;

    base_cost := case when v_can_view_details then v_cost else null end;
    begin
      v_rate := erp.resolve_rate(v_currency_id, null, v_now);
    exception
      when sqlstate 'ERP15' then
        rule_status := 'NO_RATE';
        return next;
        continue;
    end;

    if v_rate is null or v_rate = 0 then
      rule_status := 'NO_RATE';
      return next;
      continue;
    end if;

    -- resolve_cost_basis returns base-currency cost. The rate is the
    -- price-list-currency to base-currency conversion used by resolve_price.
    if v_rule.rule_method = 'markup' then
      v_raw_price := (v_cost / v_rate) * (1 + (v_rule.rule_percentage / 100));
    else
      v_raw_price := (v_cost / v_rate) / (1 - (v_rule.rule_percentage / 100));
    end if;

    if coalesce(v_increment, 0) > 0 then
      v_raw_price := round(v_raw_price / v_increment) * v_increment;
    end if;
    v_rounded_price := round(v_raw_price, coalesce(v_decimals, 2));
    rule_price := v_rounded_price;
    rule_status := 'OK';
    return next;
  end loop;
end
$function$;

-- Replace only the read RPC. Writes and resolve_price are intentionally untouched.
create or replace function public.get_product_pricing(
  p_product_id bigint,
  p_price_list_id bigint
)
returns table (
  variant_id bigint, sku text, color_name text, size_name text, is_active boolean,
  quantity_on_hand numeric, manual_price numeric, manual_price_id bigint,
  manual_valid_from timestamptz, has_future_price boolean, effective_price numeric,
  effective_currency_id bigint, price_source text, winning_rule_id bigint,
  winning_rule_name text, last_purchase_cost numeric, average_cost numeric,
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
      mp.id as manual_price_id, mp.amount as manual_price, mp.valid_from as manual_valid_from,
      coalesce(fp.has_future_price, false) as has_future_price,
      vc.last_purchase_cost, vc.average_cost
    from public.product_variants v
    left join public.product_colors pc on pc.id = v.product_color_id
    left join public.sizes s on s.id = v.size_id
    left join lateral (
      select sum(b.quantity_on_hand)::numeric as quantity_on_hand
        from public.inventory_balances b where b.variant_id = v.id
    ) ib on true
    left join lateral (
      select vp.id, vp.amount, vp.valid_from
        from public.variant_prices vp
       where vp.variant_id = v.id and vp.price_list_id = p_price_list_id
         and vp.currency_id = v_list_currency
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
    manual_price := r.manual_price; manual_price_id := r.manual_price_id;
    manual_valid_from := r.manual_valid_from; has_future_price := r.has_future_price;
    effective_price := v_amount; effective_currency_id := v_currency;
    price_source := v_source; winning_rule_id := v_rule_id; winning_rule_name := v_rule_name;
    last_purchase_cost := v_last; average_cost := v_average; profit_margin := v_margin;
    return next;
  end loop;
end
$function$;

revoke all on function public.get_product_applicable_rules(bigint,bigint) from public, anon;
revoke all on function public.get_product_rule_pricing(bigint,bigint) from public, anon;
grant execute on function public.get_product_applicable_rules(bigint,bigint) to authenticated, service_role;
grant execute on function public.get_product_rule_pricing(bigint,bigint) to authenticated, service_role;
grant execute on function public.get_product_pricing(bigint,bigint) to authenticated, service_role;

commit;
