-- PRICE-3: market cost participates only in last_purchase-based pricing.
-- PENDING ONLY. Compare live pg_get_functiondef() for resolve_price before applying.
begin;
-- One authoritative winner resolver shared by the sale path and the pricing preview.
-- Every populated scope field is a constraint; a multi-scope rule must match ALL of them.
create or replace function erp.resolve_product_pricing_rule(
  p_product_id bigint,
  p_price_list_id bigint
)
returns bigint
language sql
stable
security definer
set search_path to ''
as $function$
  select pr.id
    from public.price_rules pr
    join public.products p on p.id = p_product_id
   where pr.is_active
     and pr.calculation_method in ('markup','margin')
     and (pr.price_list_id is null or pr.price_list_id = p_price_list_id)
     and (pr.product_id is null or pr.product_id = p.id)
     and (pr.category_id is null or exists (
       select 1 from public.product_categories pc
        where pc.product_id = p.id and pc.category_id = pr.category_id
     ))
     and (pr.brand_id is null or pr.brand_id = p.brand_id)
     and (pr.product_type_id is null or pr.product_type_id = p.product_type_id)
   order by pr.priority asc,
     (pr.product_id is not null) desc,
     (pr.category_id is not null) desc,
     (pr.brand_id is not null) desc,
     (pr.product_type_id is not null) desc,
     pr.id asc
   limit 1
$function$;

create or replace function public.get_product_applicable_rules(
  p_product_id bigint,
  p_price_list_id bigint
)
returns table (
  rule_id bigint, rule_name text, rule_method text, rule_percentage numeric,
  priority integer, rank bigint, is_winning boolean, scope_type text,
  rule_cost_basis text
)
language plpgsql stable security definer set search_path to '' as $function$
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
  with candidates as (
    select pr.id, pr.name, pr.calculation_method, pr.percentage, pr.priority,
      pr.cost_basis,
      case
        when pr.product_id is not null then 'product'
        when pr.category_id is not null then 'category'
        when pr.brand_id is not null then 'brand'
        when pr.product_type_id is not null then 'product_type'
        else 'global'
      end as matched_scope,
      (pr.product_id is not null) as product_scope,
      (pr.category_id is not null) as category_scope,
      (pr.brand_id is not null) as brand_scope,
      (pr.product_type_id is not null) as product_type_scope
    from public.price_rules pr
    join public.products p on p.id = p_product_id
    where pr.is_active
      and pr.calculation_method in ('markup','margin')
      and (pr.price_list_id is null or pr.price_list_id = p_price_list_id)
      and (pr.product_id is null or pr.product_id = p.id)
      and (pr.category_id is null or exists (
        select 1 from public.product_categories pc
         where pc.product_id = p.id and pc.category_id = pr.category_id
      ))
      and (pr.brand_id is null or pr.brand_id = p.brand_id)
      and (pr.product_type_id is null or pr.product_type_id = p.product_type_id)
  ), ranked as (
    select c.*, row_number() over (
      order by c.priority asc,
        c.product_scope desc, c.category_scope desc,
        c.brand_scope desc, c.product_type_scope desc,
        c.id asc
    ) as rule_rank
    from candidates c
  )
  select r.id::bigint, r.name::text, r.calculation_method::text,
    r.percentage::numeric, r.priority::integer, r.rule_rank,
    (r.id = erp.resolve_product_pricing_rule(p_product_id, p_price_list_id)),
    r.matched_scope::text, r.cost_basis::text
  from ranked r order by r.rule_rank;
end
$function$;

create or replace function erp.resolve_pricing_cost(p_variant bigint,p_at timestamptz,p_basis text)
returns numeric language plpgsql stable security definer set search_path to '' as $function$
declare
 v_at timestamptz:=coalesce(p_at,now()); v_purchase numeric; v_purchase_at timestamptz;
 v_market numeric; v_market_at timestamptz;
begin
 if p_basis='average' then return erp.resolve_cost_basis(p_variant,v_at,'average'); end if;
 if p_basis<>'last_purchase' then perform erp.raise_err('ERP22','INVALID_STATE','أساس تكلفة التسعير غير مدعوم'); end if;
 select vc.last_purchase_cost,coalesce(vc.last_purchase_cost_at,vc.updated_at)
   into v_purchase,v_purchase_at from public.variant_costs vc where vc.variant_id=p_variant;
 select mc.cost_base,mc.created_at into v_market,v_market_at
   from public.variant_market_costs mc where mc.variant_id=p_variant and mc.created_at<=v_at
   order by mc.created_at desc,mc.id desc limit 1;
 if v_market is not null and (v_purchase is null or v_purchase_at is null or v_market_at>=v_purchase_at) then return v_market; end if;
 return erp.resolve_cost_basis(p_variant,v_at,'last_purchase');
end $function$;

-- Preserve deployed resolve_price and patch only the resolver call. Abort if source differs.
do $patch$
declare v_oid regprocedure:=to_regprocedure('public.resolve_price(bigint,bigint,bigint,timestamptz)'); v_source text; v_patched text;
begin
 if v_oid is null then raise exception 'PRICE-3: resolve_price signature not found; inspect live schema'; end if;
 v_source:=pg_get_functiondef(v_oid);
 v_patched:=replace(v_source,'erp.resolve_cost_basis(','erp.resolve_pricing_cost(');
 if v_patched=v_source then raise exception 'PRICE-3: expected resolve_cost_basis call not found; do not infer a rewrite'; end if;
 if position($old_rule$
    select r.* into v_rule from public.price_rules r
     where r.is_active
       and r.calculation_method in ('markup','margin')
       and (r.price_list_id is null or r.price_list_id = p_price_list)
       and (r.product_id is null or r.product_id = v_prod)
       and (r.brand_id is null or r.brand_id = v_brand)
       and (r.product_type_id is null or r.product_type_id = v_ptype)
       and (r.category_id is null or exists (
             select 1 from public.product_categories pc where pc.product_id = v_prod and pc.category_id = r.category_id))
     order by r.priority asc,
              (r.product_id is not null) desc, (r.category_id is not null) desc,
              (r.brand_id is not null) desc, (r.product_type_id is not null) desc,
              r.id
     limit 1;$old_rule$ in v_patched)=0 then
   raise exception 'PRICE-3: resolve_price rule-selection source differs; inspect live function before patching';
 end if;
 v_patched:=replace(v_patched,
   $old_rule$
    select r.* into v_rule from public.price_rules r
     where r.is_active
       and r.calculation_method in ('markup','margin')
       and (r.price_list_id is null or r.price_list_id = p_price_list)
       and (r.product_id is null or r.product_id = v_prod)
       and (r.brand_id is null or r.brand_id = v_brand)
       and (r.product_type_id is null or r.product_type_id = v_ptype)
       and (r.category_id is null or exists (
             select 1 from public.product_categories pc where pc.product_id = v_prod and pc.category_id = r.category_id))
     order by r.priority asc,
              (r.product_id is not null) desc, (r.category_id is not null) desc,
              (r.brand_id is not null) desc, (r.product_type_id is not null) desc,
              r.id
     limit 1;$old_rule$,
   $new_rule$
    select r.* into v_rule
      from public.price_rules r
     where r.id = erp.resolve_product_pricing_rule(v_prod, p_price_list);$new_rule$);
 if position($old_round$
  select c.rounding_increment, c.decimal_places into v_inc, v_dp from public.currencies c where c.id = v_cur;
  if coalesce(v_inc, 0) > 0 then
    v_amt := round(v_amt / v_inc) * v_inc;
  else
    v_amt := round(v_amt, coalesce(v_dp, 2));
  end if;$old_round$ in v_patched)=0 then
   raise exception 'PRICE-3: resolve_price rounding source differs; inspect live function before patching';
 end if;
 v_patched:=replace(v_patched,
   $old_round$
  select c.rounding_increment, c.decimal_places into v_inc, v_dp from public.currencies c where c.id = v_cur;
  if coalesce(v_inc, 0) > 0 then
    v_amt := round(v_amt / v_inc) * v_inc;
  else
    v_amt := round(v_amt, coalesce(v_dp, 2));
  end if;$old_round$,
   $new_round$v_amt := erp.round_currency(v_amt, v_cur);$new_round$);
 execute v_patched;
end $patch$;

-- Preserve the deployed rule-pricing function and patch only its cost,
-- winner selection and calculation order. Abort on source drift.
do $patch_rule$
declare
  v_oid regprocedure := to_regprocedure('public.get_product_rule_pricing(bigint,bigint)');
  v_source text;
  v_patched text;
begin
  if v_oid is null then
    raise exception 'PRICE-3: get_product_rule_pricing signature not found; inspect live schema';
  end if;
  v_source := pg_get_functiondef(v_oid);
  v_patched := replace(v_source, 'erp.resolve_cost_basis(', 'erp.resolve_pricing_cost(');
  if v_patched = v_source then
    raise exception 'PRICE-3: get_product_rule_pricing cost resolver call not found; inspect live schema';
  end if;

  if position($old_rule$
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
   limit 1;$old_rule$ in v_patched) = 0 then
    raise exception 'PRICE-3: get_product_rule_pricing winner source differs; inspect live schema';
  end if;

  v_patched := replace(v_patched,
    $old_rule$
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
   limit 1;$old_rule$,
    $new_rule$
  select
    pr.id as rule_id,
    pr.name as rule_name,
    pr.calculation_method as rule_method,
    pr.percentage as rule_percentage,
    pr.cost_basis as rule_cost_basis
    into v_rule
    from public.price_rules pr
   where pr.id = erp.resolve_product_pricing_rule(p_product_id, p_price_list_id);$new_rule$);

  if position($old_calc$
    if v_rule.rule_method = 'markup' then
      v_raw_price := (v_cost / v_rate) * (1 + (v_rule.rule_percentage / 100));
    else
      v_raw_price := (v_cost / v_rate) / (1 - (v_rule.rule_percentage / 100));
    end if;$old_calc$ in v_patched) = 0 then
    raise exception 'PRICE-3: get_product_rule_pricing calculation source differs; inspect live schema';
  end if;

  v_patched := replace(v_patched,
    $old_calc$
    if v_rule.rule_method = 'markup' then
      v_raw_price := (v_cost / v_rate) * (1 + (v_rule.rule_percentage / 100));
    else
      v_raw_price := (v_cost / v_rate) / (1 - (v_rule.rule_percentage / 100));
    end if;$old_calc$,
    $new_calc$
    if v_rule.rule_method = 'markup' then
      v_raw_price := v_cost * (1 + (v_rule.rule_percentage / 100));
    else
      v_raw_price := v_cost / (1 - (v_rule.rule_percentage / 100));
    end if;
    v_raw_price := v_raw_price / v_rate;$new_calc$);

  if v_patched not ilike '%erp.resolve_pricing_cost%'
     or v_patched not ilike '%erp.resolve_product_pricing_rule%'
     or v_patched not ilike '%erp.round_currency(v_raw_price, v_currency_id)%' then
    raise exception 'PRICE-3: get_product_rule_pricing patch did not preserve the shared resolver and rounding contract';
  end if;
  execute v_patched;
end $patch_rule$;

-- The diagnostic RPC shares the winner selector and ranking, but remains metadata-only.
revoke all on function erp.resolve_product_pricing_rule(bigint,bigint) from public,anon;
revoke all on function public.get_product_applicable_rules(bigint,bigint) from public,anon;
grant execute on function public.get_product_applicable_rules(bigint,bigint) to authenticated,service_role;
grant execute on function erp.resolve_product_pricing_rule(bigint,bigint) to service_role;
revoke all on function erp.resolve_pricing_cost(bigint,timestamptz,text) from public,anon;
grant execute on function erp.resolve_pricing_cost(bigint,timestamptz,text) to service_role;
notify pgrst,'reload schema';
commit;
