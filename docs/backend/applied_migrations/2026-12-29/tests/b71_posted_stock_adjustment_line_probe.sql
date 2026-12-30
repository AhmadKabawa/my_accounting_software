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
  adjustment_id bigint;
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
    select fixture_role,id from public.permissions where code in ('inventory.view','inventory.adjust','costs.view');
  insert into auth.users(id,email,aud,role) values(u,tag||'@example.invalid','authenticated','authenticated');
  insert into public.parties(party_type,name) values('PERSON',tag) returning id into fixture_party;
  insert into public.employees(party_id,branch_id,employee_code)
    values(fixture_party,b,tag) returning id into fixture_employee;
  insert into public.users(id,employee_id,username,email)
    values(u,fixture_employee,tag,tag||'@example.invalid');
  insert into public.user_roles(user_id,role_id) values(u,fixture_role);
  insert into public.user_branch_access(user_id,branch_id,can_view,can_operate) values(u,b,true,true);
  select pv.id into v from public.product_variants pv join public.products p on p.id=pv.product_id
    where pv.is_active and p.status='published' order by pv.id limit 1;
  if wh is null or v is null then raise exception 'fixture missing'; end if;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);
  set local role authenticated;
  h := jsonb_build_object('uuid',gen_random_uuid(),'warehouse_id',wh,
    'adjustment_date',now(),'reason','COUNT_CORRECTION');
  items := jsonb_build_array(jsonb_build_object('variant_id',v,'counted_quantity',1,'unit_cost',4));
  saved:=public.save_stock_adjustment(null,h,items,null);
  adjustment_id:=(saved->>'id')::bigint;
  update public.stock_adjustment_items set notes='Draft note' where stock_adjustment_id=adjustment_id;
  if not found then raise exception 'In-scope actor could not edit the allowed draft line'; end if;
  perform public.post_stock_adjustment(adjustment_id);
  begin
    update public.stock_adjustment_items set notes='Rejected change' where stock_adjustment_id=adjustment_id;
    raise exception 'Posted adjustment line unexpectedly accepted a write';
  exception when sqlstate 'ERP03' then null;
  end;
  reset role;
  if (select status from public.stock_adjustments where id=adjustment_id) is distinct from 'POSTED'
      or (select notes from public.stock_adjustment_items where stock_adjustment_id=adjustment_id) is distinct from 'Draft note'
      or (select quantity_on_hand from public.inventory_balances where variant_id=v and warehouse_id=wh) is distinct from 1 then
    raise exception 'Posted adjustment state, line or inventory movement changed unexpectedly';
  end if;
end $$;
select 'B71_POSTED_STOCK_ADJUSTMENT_LINE_PASS' as outcome;
rollback;
