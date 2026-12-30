-- Session A: run against the approved test project and keep the synthetic lock held while B runs.
begin;
set local statement_timeout='34s';
select pg_advisory_xact_lock(pg_catalog.hashtextextended('8206fe18-c758-4a0b-a0d3-018000120001',0));
select pg_backend_pid() as pid,statement_timestamp() as began_holding,pg_sleep(22),clock_timestamp() as finished_holding;
rollback;

-- Session B: begin a transaction on the test project and run the candidate without
-- its outer transaction statements. Run this assertion while A holds the lock.
-- Afterwards, repeat the original ERP22 fixture using 8206fe18-c758-4a0b-a0d3-018000120001 as h.uuid.
set local lock_timeout='900ms';
-- Approved test only. Set closeout.stock_expected to P0001 (baseline) or ERP22 (candidate).
-- Run in an outer transaction ending in ROLLBACK. Uses a synthetic empty warehouse.
do $$
declare
  u uuid := gen_random_uuid();
  tag text := 'adj' || left(replace(u::text,'-',''),16);
  b bigint;
  fixture_role bigint;
  fixture_party bigint;
  fixture_employee bigint;
  fixture_key uuid := '8206fe18-c758-4a0b-a0d3-018000120001';
  wh bigint;
  v bigint;
  h jsonb;
  items jsonb;
  saved jsonb;
  retry jsonb;
  actual numeric;
  old_version timestamptz;
  invalid_uuid uuid := gen_random_uuid();
  failed boolean;
  err_detail text;
begin
  if has_function_privilege('anon','public.save_stock_adjustment(bigint,jsonb,jsonb,timestamptz)','execute')
     or has_function_privilege('anon','public.post_stock_adjustment(bigint)','execute')
     or has_function_privilege('anon','public.stock_adjustment_balances(bigint)','execute')
     or has_function_privilege('anon','public.stock_adjustment_movements(bigint)','execute') then
    raise exception 'anon execute granted';
  end if;
  select min(id) into b from public.branches;
  if b is null then raise exception 'Test branch required'; end if;
  insert into public.warehouses(branch_id,code,name) values(b,tag,tag) returning id into wh;
  insert into public.roles(code,name) values(tag,tag) returning id into fixture_role;
  insert into public.role_permissions(role_id,permission_id)
    select fixture_role,id from public.permissions where code in ('inventory.view','inventory.adjust');
  insert into auth.users(id,email,aud,role) values(u,tag||'@example.invalid','authenticated','authenticated');
  insert into public.parties(party_type,name) values('PERSON',tag) returning id into fixture_party;
  insert into public.employees(party_id,branch_id,employee_code)
    values(fixture_party,b,tag) returning id into fixture_employee;
  insert into public.users(id,employee_id,username,email)
    values(u,fixture_employee,tag,tag||'@example.invalid');
  insert into public.user_roles(user_id,role_id) values(u,fixture_role);
  insert into public.user_branch_access(user_id,branch_id,can_view,can_operate) values(u,b,true,true);
  select id into v from public.product_variants where is_active order by id limit 1;
  if wh is null or v is null then raise exception 'fixture missing'; end if;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);
  set local role authenticated;
  h := jsonb_build_object('uuid',fixture_key,'warehouse_id',wh,
    'adjustment_date',now(),'reason','COUNT_CORRECTION');
  select coalesce((select quantity_on_hand from public.inventory_balances where variant_id=v and warehouse_id=wh),0) into actual;
  items := jsonb_build_array(jsonb_build_object('variant_id',v,'counted_quantity',0,'system_quantity',999999));
  begin
    perform public.save_stock_adjustment(null,h,items,null);
    raise exception 'Expected lock timeout while the duplicate draft key is held';
  exception when lock_not_available then null;
  end;
  if exists(select 1 from public.stock_adjustments where uuid=fixture_key) then
    raise exception 'Contended draft request left a stock adjustment';
  end if;
  reset role;
end $$;
select 'STOCK_ADJUSTMENT_CREATE_WAITED_ON_REQUEST' as outcome,pg_backend_pid() as pid,
  transaction_timestamp() as began, clock_timestamp() as finished;

rollback;
