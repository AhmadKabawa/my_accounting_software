-- Rollback-only contract check. Run on the named test project with a clean draft
-- with saved variants, a permitted price list, and an open fiscal period.
begin;
do $$
declare
  v_admin uuid;
  v_branch bigint;
  v_list bigint;
  v_product bigint;
  v_ids bigint[];
  v_state jsonb;
  v_prices bigint;
  v_adjustments bigint;
  v_conflict boolean := false;
begin
  select u.id into v_admin
  from public.users u join public.user_roles ur on ur.user_id=u.id
  join public.roles r on r.id=ur.role_id
  where u.is_active and r.is_active and r.code='SUPER_ADMIN'
  order by u.id limit 1;
  if v_admin is null then raise exception 'Missing quick setup administrator fixture'; end if;
  perform set_config('request.jwt.claim.sub',v_admin::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',v_admin,'role','authenticated')::text,true);

  select b.id,l.price_list_id into v_branch,v_list
  from public.branches b
  cross join lateral public.get_allowed_price_lists(b.id,null,null) l
  where b.is_active and erp.can_access_branch(b.id)
  order by b.id,l.is_default desc,l.price_list_id limit 1;

  select p.id,array_agg(v.id order by v.id) into v_product,v_ids
  from public.products p join public.product_variants v on v.product_id=p.id
  where p.status='draft'
    and not exists (
      select from public.product_variants pv join public.variant_prices price on price.variant_id=pv.id
      where pv.product_id=p.id and price.price_list_id=v_list
    )
    and not exists (
      select from public.product_variants pv join public.variant_costs cost on cost.variant_id=pv.id
      where pv.product_id=p.id and (cost.average_cost is not null or cost.last_purchase_cost is not null)
    )
    and not exists (
      select from public.product_variants pv join public.inventory_balances b on b.variant_id=pv.id
      where pv.product_id=p.id and b.quantity_on_hand<>0
    )
    and not exists (
      select from erp.product_quick_setup_receipts r where r.product_id=p.id
    )
  group by p.id
  having count(*) <= 500
  order by p.id limit 1;
  if v_list is null or v_product is null then
    raise exception 'Missing clean draft or allowed price list fixture';
  end if;

  begin
    perform public.finish_product_quick_setup(v_product,v_branch,'{}',v_list,40,20,'Quick setup test');
  exception when sqlstate 'ERP30' then
    v_conflict := true;
  end;
  if not v_conflict then raise exception 'Stale variant scope was accepted'; end if;

  v_state := public.finish_product_quick_setup(v_product,v_branch,v_ids,v_list,40,20,'Quick setup test');
  if not (v_state->>'complete')::boolean or not (v_state->>'is_draft')::boolean then
    raise exception 'Setup did not complete as a draft';
  end if;
  select count(*) into v_prices from public.variant_prices p
  where p.variant_id=any(v_ids) and p.price_list_id=v_list;
  select count(*) into v_adjustments from public.cost_adjustments a
  where a.target_type='VARIANT' and a.target_id=any(v_ids);

  v_state := public.get_product_quick_setup(v_product,v_branch);
  if not (v_state->>'complete')::boolean then raise exception 'Setup receipt was not readable'; end if;
  perform public.finish_product_quick_setup(v_product,v_branch,v_ids,v_list,40,20,'Quick setup retry');
  if v_prices <> (select count(*) from public.variant_prices p
      where p.variant_id=any(v_ids) and p.price_list_id=v_list)
      or v_adjustments <> (select count(*) from public.cost_adjustments a
        where a.target_type='VARIANT' and a.target_id=any(v_ids)) then
    raise exception 'A setup retry repeated a financial write';
  end if;
end $$;
rollback;
