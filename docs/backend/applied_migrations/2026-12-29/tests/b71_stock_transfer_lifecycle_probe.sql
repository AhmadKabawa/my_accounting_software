-- Approved test project only. Synthetic warehouse and user, all rows rolled back.
begin;
set local lock_timeout='4s';
set local statement_timeout='35s';
do $$
declare
  u uuid := gen_random_uuid();
  tag text := 'adj' || left(replace(u::text,'-',''),16);
  b bigint;
  fixture_role bigint;
  fixture_party bigint;
  fixture_employee bigint;
  wh bigint;
  v bigint;
  h jsonb;
  items jsonb;
  saved jsonb;
  target_wh bigint;
  transfer_id bigint;
  transfer_line bigint;
  details text;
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
  insert into public.warehouses(branch_id,code,name) values(b,tag||'to',tag||'to') returning id into target_wh;
  insert into public.roles(code,name) values(tag,tag) returning id into fixture_role;
  insert into public.role_permissions(role_id,permission_id)
    select fixture_role,id from public.permissions where code in ('inventory.view','inventory.adjust','inventory.transfer','inventory.transfer.approve','costs.view');
  insert into auth.users(id,email,aud,role) values(u,tag||'@example.invalid','authenticated','authenticated');
  insert into public.parties(party_type,name) values('PERSON',tag) returning id into fixture_party;
  insert into public.employees(party_id,branch_id,employee_code)
    values(fixture_party,b,tag) returning id into fixture_employee;
  insert into public.users(id,employee_id,username,email)
    values(u,fixture_employee,tag,tag||'@example.invalid');
  insert into public.user_roles(user_id,role_id) values(u,fixture_role);
  insert into public.user_branch_access(user_id,branch_id,can_view,can_operate) values(u,b,true,true);
  select pv.id into v from public.product_variants pv join public.products p on p.id=pv.product_id
    where pv.is_active and p.status='published' and erp.variant_cost_base(pv.id)>0 order by pv.id limit 1;
  if wh is null or v is null then raise exception 'fixture missing'; end if;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);
  set local role authenticated;
  h := jsonb_build_object('uuid',gen_random_uuid(),'warehouse_id',wh,
    'adjustment_date',now(),'reason','COUNT_CORRECTION');
  items := jsonb_build_array(jsonb_build_object('variant_id',v,'counted_quantity',1,'unit_cost',4));
  saved:=public.save_stock_adjustment(null,h,items,null);
  perform public.post_stock_adjustment((saved->>'id')::bigint);
  h:=jsonb_build_object('uuid',gen_random_uuid(),'from_warehouse_id',wh,'to_warehouse_id',target_wh);
  items:=jsonb_build_array(jsonb_build_object('variant_id',v,'quantity_requested',1));
  saved:=public.save_stock_transfer_draft(null,h,items);
  transfer_id:=(saved->>'id')::bigint;
  select id into strict transfer_line from public.stock_transfer_items where stock_transfer_id=transfer_id;
  begin
    perform public.save_stock_transfer_draft(transfer_id,h||jsonb_build_object('updated_at','2000-01-01T00:00:00Z'),items);
    raise exception 'Stock transfer accepted a stale revision';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics details=pg_exception_detail;
    if details is distinct from 'TRANSFER_VERSION_CONFLICT' then raise; end if;
  end;
  update public.stock_transfer_items set notes='Draft line' where id=transfer_line;
  if not found then raise exception 'In-scope user could not edit this draft transfer line'; end if;
  perform public.approve_transfer(transfer_id);
  perform public.ship_transfer(transfer_id,'[]');
  begin
    update public.stock_transfer_items set notes='Rejected transit edit' where id=transfer_line;
    raise exception 'In-transit transfer line accepted an ordinary write';
  exception when sqlstate 'ERP03' then null;
  end;
  perform public.receive_transfer(transfer_id,
    jsonb_build_array(jsonb_build_object('item_id',transfer_line,'quantity_received',1)));
  begin
    update public.stock_transfer_items set notes='Rejected received edit' where id=transfer_line;
    raise exception 'Received transfer line accepted an ordinary write';
  exception when sqlstate 'ERP03' then null;
  end;
  reset role;
  if (select status from public.stock_transfers where id=transfer_id) is distinct from 'RECEIVED'
     or (select notes from public.stock_transfer_items where id=transfer_line) is distinct from 'Draft line'
     or (select quantity_on_hand from public.inventory_balances where warehouse_id=wh and variant_id=v) is distinct from 0
     or (select quantity_on_hand from public.inventory_balances where warehouse_id=target_wh and variant_id=v) is distinct from 1 then
    raise exception 'Transfer status, line integrity or warehouse balance failed';
  end if;
end $$;
select 'B71_STOCK_TRANSFER_LIFECYCLE_AND_STALE_REVISION_PASS' as outcome;
rollback;
