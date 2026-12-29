-- Rollback-only authorization and cursor contract on the isolated test project.
begin;
do $$
declare admin_id uuid; limited_id uuid; v_product bigint; v_expected bigint;
  v_actual bigint; v_cursor bigint; p record; v_denied boolean := false;
begin
  select u.id into admin_id from public.users u join public.user_roles ur on ur.user_id=u.id
  join public.roles r on r.id=ur.role_id
  where u.is_active and r.is_active and r.code='SUPER_ADMIN' limit 1;
  select u.id into limited_id from public.users u
  where u.is_active and u.id<>admin_id and exists (
    select 1 from public.user_branch_access a where a.user_id=u.id and (a.can_view or a.can_operate)
  ) limit 1;
  if admin_id is null then raise exception 'Missing administrator fixture'; end if;
  if limited_id is null then raise notice 'NOT_VERIFIED: no limited branch user fixture'; end if;

  perform set_config('request.jwt.claim.sub','',true);
  perform set_config('request.jwt.claims','{}',true);
  if exists(select from public.get_cost_adjustment_batches()) then
    raise exception 'Anonymous adjustment access';
  end if;
  begin
    perform public.get_product_activity(1);
  exception when sqlstate 'ERP16' then v_denied:=true;
  end;
  if not v_denied then raise exception 'Anonymous activity access'; end if;

  for p in select uid from unnest(array[admin_id,limited_id]) as u(uid) where uid is not null loop
    perform set_config('request.jwt.claim.sub',p.uid::text,true);
    perform set_config('request.jwt.claims',jsonb_build_object('sub',p.uid,'role','authenticated')::text,true);
    for v_product in select distinct product_id from public.product_variants loop
      -- Explicit allowed/denied branch checks; a branchless cost event is
      -- visible only with costs.view. Check each group, not only total count.
      select count(distinct coalesce(m.batch_id::text,'stock:'||m.id::text))
        into v_expected from public.stock_movements m
        join public.product_variants v on v.id=m.variant_id
        join public.warehouses w on w.id=m.warehouse_id
        where v.product_id=v_product and erp.has_permission('inventory.view')
          and erp.can_access_branch(w.branch_id) and erp.can_access_warehouse(w.id);
      select count(*) into v_actual from public.get_product_activity(v_product,array['quantity']);
      if v_expected<>v_actual then raise exception 'Incorrect branch-scoped activity'; end if;
      if exists(
        select 1 from public.get_product_activity(v_product,array['quantity']) a
        cross join lateral jsonb_array_elements(a.changes) c
        where c ? 'unit_cost' or c ? 'old_cost' or c ? 'new_cost'
      ) then raise exception 'Inventory activity leaks costs'; end if;
      if not erp.has_permission('costs.view') and exists(
        select from public.get_product_activity(v_product,array['cost'])
      ) then raise exception 'Unauthorized cost activity'; end if;
    end loop;
    if not erp.has_permission('costs.view') and exists(select from public.get_cost_adjustment_batches()) then
      raise exception 'Unauthorized cost history';
    end if;
    select min(batch_cursor) into v_cursor from public.get_cost_adjustment_batches(p_limit=>1);
    if v_cursor is not null and exists(
      select from public.get_cost_adjustment_batches(p_limit=>100,p_cursor=>v_cursor)
      where batch_cursor>=v_cursor
    ) then raise exception 'Cursor repeats previous group'; end if;
  end loop;
end $$;
rollback;
