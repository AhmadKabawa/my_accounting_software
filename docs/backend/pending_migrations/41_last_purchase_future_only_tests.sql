-- Rollback-only: test variant and model writes without stock revaluation.
begin;
do $$
declare uid uuid; pid bigint; vid bigint; cid bigint; expected jsonb; actual jsonb;
begin
  select u.id into uid from public.users u join public.user_roles ur on ur.user_id=u.id
  join public.roles r on r.id=ur.role_id
  where u.is_active and r.is_active and r.code='SUPER_ADMIN' limit 1;
  select v.product_id into pid from public.product_variants v
    join public.variant_costs c on c.variant_id=v.id
    where c.last_purchase_cost is not null
      and not exists(select 1 from public.product_variants pv join public.inventory_balances b
        on b.variant_id=pv.id where pv.product_id=v.product_id and b.quantity_on_hand>0)
    limit 1;
  select id into cid from public.currencies where is_base and is_active limit 1;
  select id into vid from public.product_variants where product_id=pid limit 1;
  if uid is null or vid is null or cid is null then raise exception 'Missing no-stock test fixture'; end if;
  perform set_config('request.jwt.claim.sub',uid::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',uid,'role','authenticated')::text,true);
  select jsonb_object_agg(v.id,to_jsonb(c.last_purchase_cost)) into expected
    from public.product_variants v left join public.variant_costs c on c.variant_id=v.id where v.product_id=pid;
  perform public.set_variant_cost(vid,7,cid,'B2 rollback fixture');
  perform public.set_model_cost(pid,8,cid,'B2 rollback fixture');
  select jsonb_object_agg(v.id,to_jsonb(c.last_purchase_cost)) into actual
    from public.product_variants v left join public.variant_costs c on c.variant_id=v.id where v.product_id=pid;
  if expected is distinct from actual then raise exception 'Manual cost changed last purchase'; end if;
  if exists(select from public.product_variants v left join public.variant_costs c on c.variant_id=v.id
    where v.product_id=pid and c.average_cost is distinct from 8::numeric) then
    raise exception 'Accounting cost did not update';
  end if;
end $$;
rollback;
