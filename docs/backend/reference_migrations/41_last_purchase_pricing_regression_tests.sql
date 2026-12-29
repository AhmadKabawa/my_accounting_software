-- Test project only, rollback-only. Uses current purchasing/pricing fixtures.
-- B2 may change average-cost margin alerts. Last-purchase rule prices and
-- comparisons against those rule prices must stay the same.
begin;
do $$
declare
  v_admin uuid;
  v_base bigint;
  v_at timestamptz := now();
  v_price record;
  v_alert record;
  v_before jsonb;
  v_after jsonb;
begin
  select u.id into v_admin
  from public.users u join public.user_roles ur on ur.user_id=u.id
  join public.roles r on r.id=ur.role_id
  where u.is_active and r.is_active and r.code='SUPER_ADMIN'
  order by u.id limit 1;
  select id into v_base from public.currencies where is_active and is_base;
  if v_admin is null or v_base is null then raise exception 'Missing B2 test identity'; end if;
  perform set_config('request.jwt.claim.sub',v_admin::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',v_admin,'role','authenticated')::text,true);

  select v.id as variant_id,pl.id as list_id,c.average_cost,
         to_jsonb(p) as resolved
  into v_price
  from public.product_variants v
  join public.variant_costs c on c.variant_id=v.id
  join public.price_lists pl on pl.is_active and pl.currency_id=v_base
  cross join lateral erp.pick_price_rule(v.product_id,pl.id,v_at) rule
  cross join lateral erp.resolve_price_core(v.id,pl.id,v_base,v_at) p
  where v.is_active and c.last_purchase_cost is not null
    and rule.cost_basis='last_purchase' and p.source like 'RULE:%'
    and not exists (
      select 1 from public.inventory_balances b
      where b.variant_id=v.id and b.quantity_on_hand>0
    )
  order by v.id,pl.id limit 1;
  if not found then raise exception 'Missing no-stock last-purchase price fixture'; end if;

  perform public.set_variant_cost(v_price.variant_id,
    coalesce(v_price.average_cost,0)+1,v_base,'B2 rollback pricing fixture');
  select to_jsonb(p) into v_after
  from erp.resolve_price_core(v_price.variant_id,v_price.list_id,v_base,v_at) p;
  if v_price.resolved is distinct from v_after then
    raise exception 'Manual cost changed a last-purchase rule price';
  end if;

  select v.id as variant_id,v.product_id,pl.id as list_id,c.average_cost
  into v_alert
  from public.product_variants v
  join public.variant_costs c on c.variant_id=v.id
  join public.price_lists pl on pl.is_active and pl.currency_id=v_base
  cross join lateral erp.pick_price_rule(v.product_id,pl.id,v_at) rule
  where v.is_active and c.last_purchase_cost is not null
    and rule.cost_basis='last_purchase'
    and not exists (
      select 1 from public.inventory_balances b
      where b.variant_id=v.id and b.quantity_on_hand>0
    )
    and exists (
      select 1 from erp.price_alerts(pl.id,v.product_id) a
      where a.variant_id=v.id and a.alert_type='DIFFERS_FROM_RULE'
    )
  order by v.id,pl.id limit 1;
  if not found then raise exception 'Missing no-stock last-purchase alert fixture'; end if;

  select jsonb_agg(to_jsonb(a) order by a.rule_id,a.rule_price) into v_before
  from erp.price_alerts(v_alert.list_id,v_alert.product_id) a
  where a.variant_id=v_alert.variant_id and a.alert_type='DIFFERS_FROM_RULE';
  perform public.set_variant_cost(v_alert.variant_id,
    coalesce(v_alert.average_cost,0)+1,v_base,'B2 rollback alert fixture');
  select jsonb_agg(to_jsonb(a) order by a.rule_id,a.rule_price) into v_after
  from erp.price_alerts(v_alert.list_id,v_alert.product_id) a
  where a.variant_id=v_alert.variant_id and a.alert_type='DIFFERS_FROM_RULE';
  if v_before is distinct from v_after then
    raise exception 'Manual cost changed a last-purchase rule alert';
  end if;
end $$;
rollback;
