-- Rollback-only checks for 11_pricing_tab_rule_price.sql.
-- Run after migration 10 then 11 on an isolated database. Never apply this file.
begin;

select set_config(
  'test.super_admin_uid',
  coalesce((
    select ur.user_id::text
      from public.user_roles ur
      join public.roles r on r.id = ur.role_id
     where r.code = 'SUPER_ADMIN'
     order by ur.id
     limit 1
  ), ''),
  true
);

do $identity$
begin
  if coalesce(current_setting('test.super_admin_uid', true), '') = '' then
    raise exception 'Pricing rule tests require a SUPER_ADMIN fixture in user_roles';
  end if;
end
$identity$;

select set_config('request.jwt.claim.sub', current_setting('test.super_admin_uid'), true);
select set_config(
  'request.jwt.claims',
  json_build_object('sub', current_setting('test.super_admin_uid'), 'role', 'authenticated')::text,
  true
);

do $test$
declare
  v_product bigint;
  v_list bigint;
  v_variant bigint;
  v_rule_price numeric;
  v_resolved numeric;
  v_cost numeric;
  v_base bigint := erp.base_currency_id();
  v_status text;
  v_manual_id bigint;
  v_currency bigint;
  v_has_price_rule boolean;
  v_has_scope_order boolean;
  v_has_permission_guard boolean;
  v_has_stock_mask boolean;
  v_has_rule_mask boolean;
  v_has_cost_mask boolean;
  v_no_cost_tested boolean := false;
  v_applicable_count integer;
begin
  if to_regprocedure('public.get_product_rule_pricing(bigint,bigint)') is null
     or to_regprocedure('public.get_product_applicable_rules(bigint,bigint)') is null then
    raise exception 'Migration 11 RPCs are missing';
  end if;

  select pg_get_functiondef('public.get_product_rule_pricing(bigint,bigint)'::regprocedure)
      ilike '%erp.resolve_cost_basis%'
     and pg_get_functiondef('public.get_product_rule_pricing(bigint,bigint)'::regprocedure)
      ilike '%erp.resolve_rate%'
     and pg_get_functiondef('public.get_product_rule_pricing(bigint,bigint)'::regprocedure)
      ilike '%erp.round_currency%'
    into v_has_price_rule;
  if not v_has_price_rule then
    raise exception 'Rule-price function must resolve cost, rate and currency rounding';
  end if;

  select pg_get_functiondef('public.get_product_applicable_rules(bigint,bigint)'::regprocedure)
      ilike '%priority asc%'
     and pg_get_functiondef('public.get_product_applicable_rules(bigint,bigint)'::regprocedure)
      ilike '%specificity asc%'
     and pg_get_functiondef('public.get_product_applicable_rules(bigint,bigint)'::regprocedure)
      ilike '%row_number%'
    into v_has_scope_order;
  if not v_has_scope_order then
    raise exception 'Applicable rules must rank priority, specificity and id deterministically';
  end if;

  select pg_get_functiondef('public.get_product_pricing(bigint,bigint)'::regprocedure)
      ilike '%catalog.manage%'
     and pg_get_functiondef('public.get_product_pricing(bigint,bigint)'::regprocedure)
      ilike '%costs.view%'
    into v_has_permission_guard;
  select pg_get_functiondef('public.get_product_pricing(bigint,bigint)'::regprocedure)
      ilike '%inventory.view%'
     and pg_get_functiondef('public.get_product_pricing(bigint,bigint)'::regprocedure)
      ilike '%case when v_can_view_stock%'
    into v_has_stock_mask;
  select pg_get_functiondef('public.get_product_rule_pricing(bigint,bigint)'::regprocedure)
      ilike '%case when v_can_view_details%'
     and pg_get_functiondef('public.get_product_rule_pricing(bigint,bigint)'::regprocedure)
      ilike '%rule_name := v_rule.rule_name%'
    into v_has_rule_mask;
  select pg_get_functiondef('public.get_product_pricing(bigint,bigint)'::regprocedure)
      ilike '%if v_can_view_cost then%'
    into v_has_cost_mask;
  if not v_has_permission_guard or not v_has_stock_mask or not v_has_rule_mask or not v_has_cost_mask then
    raise exception 'Product pricing read permission, rule/cost detail mask, or inventory quantity mask is missing';
  end if;

  -- Find a real active rule/cost/list fixture with no manual override.
  select r.product_id, pl.id, v.id, pl.currency_id
    into v_product, v_list, v_variant, v_currency
    from public.price_rules r
    join public.price_lists pl on pl.is_active
      and (r.price_list_id is null or r.price_list_id=pl.id)
    join public.product_variants v on v.product_id=r.product_id
    join public.variant_costs vc on vc.variant_id=v.id
   where r.is_active and r.product_id is not null
     and r.calculation_method in ('markup','margin')
     and (case when r.cost_basis='average' then vc.average_cost else vc.last_purchase_cost end) is not null
     and not exists (
       select 1 from public.variant_prices vp
        where vp.variant_id=v.id and vp.price_list_id=pl.id
          and (vp.valid_from is null or vp.valid_from<=now())
          and (vp.valid_to is null or vp.valid_to>now())
     )
     and exists (
       select 1 from public.get_product_rule_pricing(r.product_id,pl.id) rp
        where rp.variant_id=v.id and rp.rule_status='OK'
     )
   order by r.priority, r.id, pl.id, v.id limit 1;

  if v_variant is null then
    raise exception 'Applicable-rule test requires a product with an active rule';
  end if;

  if v_variant is not null then
    select count(*) into v_applicable_count
      from public.get_product_applicable_rules(v_product, v_list);
    if v_applicable_count < 1 then
      raise exception 'Product with an active rule returned no applicable-rule rows';
    end if;

    select rule_price, rule_status into v_rule_price, v_status
      from public.get_product_rule_pricing(v_product,v_list)
     where variant_id=v_variant;
    select rp.amount into v_resolved
      from public.resolve_price(v_variant,v_list,null,now()) rp;
    if v_status <> 'OK' or v_rule_price is distinct from v_resolved then
      raise exception 'Rule price does not match resolve_price: %, %, %',v_status,v_rule_price,v_resolved;
    end if;

    -- A manual price must not suppress the independently calculated rule price.
    insert into public.variant_prices(variant_id,price_list_id,currency_id,amount,valid_from)
    values(v_variant,v_list,v_currency,987654.321,now())
    returning id into v_manual_id;
    if not exists (
      select 1 from public.get_product_rule_pricing(v_product,v_list)
       where variant_id=v_variant and rule_price is not null and rule_status='OK'
    ) then
      raise exception 'Manual price suppressed the rule-price preview';
    end if;
    delete from public.variant_prices where id=v_manual_id;
  end if;

  -- The function must preserve an explicit no-rule result for a product whose
  -- variants are not covered by an active rule for the selected list.
  select v.product_id, pl.id
    into v_product, v_list
    from public.product_variants v
    cross join public.price_lists pl
   where pl.is_active
     and not exists (
       select 1 from public.get_product_applicable_rules(v.product_id,pl.id)
     )
   order by v.product_id, pl.id limit 1;
  if v_product is not null and exists (
    select 1 from public.get_product_rule_pricing(v_product,v_list)
     where rule_status <> 'NO_RULE'
  ) then
    raise exception 'Product without applicable rules did not return NO_RULE';
  end if;

  -- The winner must be rank 1 and the only row marked winning.
  select r.product_id, pl.id into v_product, v_list
    from public.price_rules r
    join public.price_lists pl on pl.is_active
      and (r.price_list_id is null or r.price_list_id=pl.id)
   where r.is_active
   order by r.product_id, pl.id limit 1;
  if v_product is not null and exists (
    select 1 from public.get_product_applicable_rules(v_product,v_list)
     where (rank=1) is distinct from is_winning
  ) then
    raise exception 'Rule rank/is_winning mismatch';
  end if;

  -- NO_COST: locate an applicable product-scoped rule whose variant has no
  -- resolvable basis, then assert the row is retained with the explicit state.
  for v_product, v_list, v_variant in
    select pr.product_id, pl.id, v.id
      from public.price_rules pr
      join public.price_lists pl on pl.is_active
        and (pr.price_list_id is null or pr.price_list_id=pl.id)
      join public.product_variants v on v.product_id=pr.product_id
     where pr.is_active and pr.product_id is not null
       and pr.calculation_method in ('markup','margin')
       and not exists (
         select 1 from public.variant_prices vp
          where vp.variant_id=v.id and vp.price_list_id=pl.id
            and (vp.valid_from is null or vp.valid_from<=now())
            and (vp.valid_to is null or vp.valid_to>now())
       )
     order by pr.id, pl.id, v.id
  loop
    begin
      v_cost := erp.resolve_cost_basis(v_variant,now(),
        (select rule_cost_basis from public.get_product_applicable_rules(v_product,v_list) where is_winning limit 1));
    exception when sqlstate 'ERP15' then
      v_cost := null;
    end;
    if v_cost is null then
      select rule_status into v_status
        from public.get_product_rule_pricing(v_product,v_list)
       where variant_id=v_variant;
      if v_status = 'NO_COST' then v_no_cost_tested := true; exit; end if;
    end if;
  end loop;

  if not v_no_cost_tested then
    raise exception 'NO_COST fixture was not found for the rule-price status test';
  end if;

  -- Verify deterministic rank order and exactly one winner when candidates exist.
  select r.product_id, pl.id into v_product, v_list
    from public.price_rules r
    join public.price_lists pl on pl.is_active
      and (r.price_list_id is null or r.price_list_id=pl.id)
   where r.is_active and r.product_id is not null
   order by r.product_id, pl.id limit 1;
  if v_product is not null then
    if (select count(*) filter (where is_winning)
          from public.get_product_applicable_rules(v_product,v_list)) > 1 then
      raise exception 'More than one applicable rule is marked as winning';
    end if;
    if exists (
      select 1
        from public.get_product_applicable_rules(v_product,v_list) a
       where a.rank > 1 and a.is_winning
    ) then
      raise exception 'A non-first applicable rule is marked as winning';
    end if;
    if exists (
      select 1 from (
        select a.rank,
          row_number() over (
            order by a.priority asc,
              case a.scope_type
                when 'product' then 1 when 'category' then 2
                when 'brand' then 3 when 'product_type' then 4 else 5
              end asc,
              a.rule_id asc
          ) as expected_rank
        from public.get_product_applicable_rules(v_product,v_list) a
      ) ranked
      where ranked.rank <> ranked.expected_rank
    ) then
      raise exception 'Applicable rules are not ordered by priority, specificity and id';
    end if;
  end if;


  -- NO_RATE: revoke the approved rate for a costed non-base currency fixture.
  select pr.product_id, pl.id, pl.currency_id, v.id
    into v_product, v_list, v_currency, v_variant
    from public.price_rules pr
    join public.price_lists pl on pl.is_active and pl.currency_id <> v_base
      and (pr.price_list_id is null or pr.price_list_id=pl.id)
    join public.product_variants v on v.product_id=pr.product_id
    join public.variant_costs vc on vc.variant_id=v.id
   where pr.is_active and pr.product_id is not null
     and pr.calculation_method in ('markup','margin')
     and (case when pr.cost_basis='average' then vc.average_cost else vc.last_purchase_cost end) is not null
     and not exists (
       select 1 from public.variant_prices vp
        where vp.variant_id=v.id and vp.price_list_id=pl.id
          and (vp.valid_from is null or vp.valid_from<=now())
          and (vp.valid_to is null or vp.valid_to>now())
     )
     and exists (
       select 1 from public.get_product_rule_pricing(pr.product_id,pl.id) rp
        where rp.variant_id=v.id and rp.rule_status='OK'
     )
   order by pr.id, pl.id, v.id limit 1;
  if v_variant is not null then
    update public.exchange_rates
       set is_approved=false
     where is_approved
       and ((from_currency_id=v_currency and to_currency_id=v_base)
         or (from_currency_id=v_base and to_currency_id=v_currency));
    select rule_status into v_status
      from public.get_product_rule_pricing(v_product,v_list)
     where variant_id=v_variant;
    if v_status <> 'NO_RATE' then
      raise exception 'Missing exchange rate did not return NO_RATE (got %)',v_status;
    end if;
  end if;


  -- Deterministic NO_RULE case: temporarily deactivate every rule in this
  -- transaction so even global rules cannot match the selected product.
  select v.product_id, pl.id, v.id
    into v_product, v_list, v_variant
    from public.product_variants v
    join public.price_lists pl on pl.is_active
   order by v.product_id, pl.id, v.id limit 1;
  if v_variant is not null then
    update public.price_rules set is_active=false where is_active;
    select rule_status into v_status
      from public.get_product_rule_pricing(v_product,v_list)
     where variant_id=v_variant;
    if v_status <> 'NO_RULE' then
      raise exception 'Product without active rules did not return NO_RULE (got %)',v_status;
    end if;
  end if;
end
$test$;

-- Unprivileged callers must be rejected at the RPC boundary.
set local role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-000000000001', 'role', 'authenticated')::text,
  true
);
do $permission_test$
declare
  v_product bigint;
  v_list bigint;
  v_denied boolean := false;
begin
  select p.id, pl.id into v_product, v_list
    from public.products p cross join public.price_lists pl
   where pl.is_active limit 1;
  begin
    perform * from public.get_product_rule_pricing(v_product,v_list);
  exception
    when sqlstate 'ERP16' then v_denied := true;
    when insufficient_privilege then v_denied := true;
  end;
  if not v_denied then
    raise exception 'Unauthorised user was allowed to read rule pricing';
  end if;

  v_denied := false;
  begin
    perform * from public.get_product_applicable_rules(v_product,v_list);
  exception
    when sqlstate 'ERP16' then v_denied := true;
    when insufficient_privilege then v_denied := true;
  end;
  if not v_denied then
    raise exception 'Unauthorised user was allowed to read applicable rules';
  end if;

  v_denied := false;
  begin
    perform * from public.get_product_pricing(v_product,v_list);
  exception
    when sqlstate 'ERP16' then v_denied := true;
    when insufficient_privilege then v_denied := true;
  end;
  if not v_denied then
    raise exception 'Unauthorised user was allowed to read product pricing';
  end if;
end
$permission_test$;
reset role;

rollback;
