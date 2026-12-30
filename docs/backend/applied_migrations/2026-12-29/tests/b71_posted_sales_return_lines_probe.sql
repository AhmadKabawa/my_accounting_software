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
  customer bigint;
  sale_doc bigint;
  sale_line bigint;
  return_doc bigint;
  return_line bigint;
  returned jsonb;
  ccy bigint:=erp.base_currency_id();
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
    select fixture_role,id from public.permissions where code in ('inventory.view','inventory.adjust','costs.view','sales.create','sales.post','sales.return','sales.view','parties.view');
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
  select id into strict customer from public.customers where is_active order by id limit 1;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);
  set local role authenticated;
  h := jsonb_build_object('uuid',gen_random_uuid(),'warehouse_id',wh,
    'adjustment_date',now(),'reason','COUNT_CORRECTION');
  items := jsonb_build_array(jsonb_build_object('variant_id',v,'counted_quantity',1,'unit_cost',4));
  saved:=public.save_stock_adjustment(null,h,items,null);
  perform public.post_stock_adjustment((saved->>'id')::bigint);
  insert into public.sales(branch_id,customer_id,channel,invoice_number,sale_date,currency_id,subtotal,total_amount)
    values(b,customer,'ONLINE',upper(tag)||'-S',now(),ccy,10,10) returning id into sale_doc;
  insert into public.sale_items(sale_id,variant_id,warehouse_id,quantity,list_price,list_price_currency_id,unit_price,total_price)
    values(sale_doc,v,wh,1,10,ccy,10,10) returning id into sale_line;
  update public.sale_items set unit_price=unit_price where id=sale_line;
  if not found then raise exception 'Allowed draft sale line matched no row'; end if;
  perform public.post_sale(sale_doc);
  begin
    update public.sale_items set unit_price=unit_price where id=sale_line;
    raise exception 'Posted sale line accepted an ordinary edit';
  exception when sqlstate 'ERP03' then null;
  end;

  returned:=public.create_and_post_sales_return(jsonb_build_object(
    'request_id',gen_random_uuid(),'sale_id',sale_doc,'warehouse_id',wh,'refund_method','CUSTOMER_CREDIT',
    'items',jsonb_build_array(jsonb_build_object('sale_item_id',sale_line,'quantity',1,
      'condition','SELLABLE','reason',tag,'restock',true))));
  return_doc:=(returned->>'return_id')::bigint;
  select id into strict return_line from public.sales_return_items where sales_return_id=return_doc;
  begin
    update public.sales_return_items set notes='Rejected return edit' where id=return_line;
    raise exception 'Posted sales return line accepted an ordinary edit';
  exception when sqlstate 'ERP03' then null;
  end;
  reset role;
  if (select doc_status from public.sales where id=sale_doc) is distinct from 'POSTED'
     or (select status from public.sales_returns where id=return_doc) is distinct from 'POSTED'
     or (select notes from public.sales_return_items where id=return_line) is not null then
    raise exception 'Posted sale, return or saved draft note changed';
  end if;
end $$;
select 'B71_POSTED_SALES_AND_RETURN_LINES_PASS' as outcome;
rollback;
