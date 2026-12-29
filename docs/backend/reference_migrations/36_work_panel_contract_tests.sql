-- Rollback-only contract checks. Run only on project test vaude store with claude.
begin;
do $$
declare v_product bigint; v_ids bigint[]; v_currency bigint; v_uid uuid;
  v_result jsonb; v_batch uuid; v_n integer; v_before bigint; v_after bigint;
  v_cost numeric; v_denied boolean := false;
begin
  select u.id into v_uid from public.users u join public.user_roles ur on ur.user_id=u.id
    join public.roles r on r.id=ur.role_id where u.is_active and r.is_active and r.code='SUPER_ADMIN' limit 1;
  select v.product_id,array_agg(v.id order by v.id) into v_product,v_ids from public.product_variants v
    group by v.product_id having count(*) between 2 and 500 order by v.product_id limit 1;
  select id into v_currency from public.currencies where is_base and is_active limit 1;
  if v_uid is null or v_product is null or v_currency is null then raise exception 'Missing isolated test fixture'; end if;
  if not exists(select 1 from public.permissions where code='catalog.view') then raise exception 'B7 missing'; end if;
  perform set_config('request.jwt.claim.sub','',true);
  perform set_config('request.jwt.claims','{}',true);
  begin perform public.get_product_context(v_product); exception when sqlstate 'ERP16' then v_denied := true; end;
  if not v_denied then raise exception 'B4 did not deny missing authentication'; end if;
  v_denied := false;
  begin perform public.set_variants_cost(v_ids,1,v_currency,'rollback fixture'); exception when sqlstate 'ERP16' then v_denied:=true; end;
  if not v_denied then raise exception 'B1 did not deny missing authentication'; end if;
  v_denied := false;
  begin perform public.get_product_activity(v_product); exception when sqlstate 'ERP16' then v_denied:=true; end;
  if not v_denied then raise exception 'B5 did not deny missing authentication'; end if;
  perform set_config('request.jwt.claim.sub',v_uid::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',v_uid,'role','authenticated')::text,true);
  v_result := public.get_product_context(v_product);
  if (v_result->>'id')::bigint<>v_product or jsonb_array_length(v_result->'variants')<>cardinality(v_ids)
    then raise exception 'B4 wrong product identity'; end if;
  select count(*) into v_before from public.cost_adjustments;
  v_denied := false;
  begin
    perform public.set_variants_cost(v_ids||array[-1::bigint],1,v_currency,'rollback fixture');
  exception when sqlstate 'ERP22' then v_denied := true; end;
  select count(*) into v_after from public.cost_adjustments;
  if not v_denied or v_before<>v_after then raise exception 'B1 invalid subset was not atomic'; end if;
  -- Use the existing average cost where possible. Fixture is always rolled back.
  select coalesce(max(average_cost),0) into v_cost from public.variant_costs where variant_id=any(v_ids);
  select b.batch_id,b.affected_count into v_batch,v_n from public.set_variants_cost(v_ids,v_cost,v_currency,'rollback fixture') b;
  if v_n<>cardinality(v_ids) then raise exception 'B1 incorrect count'; end if;
  if (select count(*) from public.cost_adjustments a where a.batch_id=v_batch)<>v_n then
    raise exception 'B3 missing batch rows'; end if;
  if (select count(*) from public.get_product_activity(v_product,array['cost']) a where a.batch_id=v_batch)<>1 then
    raise exception 'B5 batch not grouped'; end if;
  -- Exercise the closed-period branch inside an exception subtransaction. No period change survives.
  v_denied := false;
  begin
    update public.fiscal_periods set status='CLOSED' where current_date between start_date and end_date;
    perform public.set_variants_cost(v_ids,v_cost,v_currency,'closed period fixture');
    raise exception 'Expected ERP08';
  exception when sqlstate 'ERP08' then v_denied := true; end;
  if not v_denied then raise exception 'B1 did not reject closed period'; end if;
end $$;
rollback;
