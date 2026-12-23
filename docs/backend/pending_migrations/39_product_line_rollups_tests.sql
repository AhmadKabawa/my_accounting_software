-- Run in isolated test project only; no persistent writes.
begin;
do $$
declare v_admin uuid; v_reader uuid; v_ids bigint[]; v_branch bigint; v_denied boolean:=false;
begin
  select u.id into v_admin from public.users u join public.user_roles ur on ur.user_id=u.id
    join public.roles r on r.id=ur.role_id where u.is_active and r.is_active and r.code='SUPER_ADMIN' limit 1;
  select array_agg(id) into v_ids from (select id from public.products order by id limit 50) p;
  select id into v_branch from public.branches where is_active order by id limit 1;
  if v_admin is null or v_ids is null or v_branch is null then raise exception 'Missing test fixtures'; end if;
  perform set_config('request.jwt.claim.sub','',true);
  perform set_config('request.jwt.claims','{}',true);
  begin
    perform public.get_product_rollups(v_ids,array['average_cost'],v_branch);
  exception when sqlstate 'ERP16' then v_denied:=true;
  end;
  if not v_denied then raise exception 'Anonymous access allowed'; end if;
  perform set_config('request.jwt.claim.sub',v_admin::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',v_admin,'role','authenticated')::text,true);
  execute 'set local role authenticated';
  if exists(select 1 from public.get_product_rollups(v_ids,array['quantity','price'],null)) then
    raise exception 'Branch-free quantity/price returned';
  end if;
  if exists(select 1 from public.get_product_rollups(v_ids,array['average_cost'],v_branch) r
    where r.measure<>'average_cost' or not r.product_id=any(v_ids) or r.missing_count>r.variant_count) then
    raise exception 'Aggregate contract violation';
  end if;
  perform public.get_product_rollups(v_ids,array['price','quantity','average_cost','last_purchase_cost'],v_branch);
  execute 'reset role';
  select u.id into v_reader from public.users u join public.user_roles ur on ur.user_id=u.id
    join public.roles r on r.id=ur.role_id where u.is_active and r.is_active and r.code='WAREHOUSE' limit 1;
  if v_reader is not null then
    perform set_config('request.jwt.claim.sub',v_reader::text,true);
    perform set_config('request.jwt.claims',jsonb_build_object('sub',v_reader,'role','authenticated')::text,true);
    execute 'set local role authenticated';
    if not erp.has_permission('costs.view') and exists(
      select 1 from public.get_product_rollups(v_ids,array['average_cost'],null)
    ) then raise exception 'Unauthorized cost measure returned'; end if;
    execute 'reset role';
  end if;
end $$;
rollback;
