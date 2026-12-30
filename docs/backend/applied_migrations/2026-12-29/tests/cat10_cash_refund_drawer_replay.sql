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
  cashier_session bigint;
  terminal bigint;
  cash_account bigint;
  bank bigint;
  customer_party bigint;
  source_payment bigint;
  source_line bigint;
  refund bigint;
  paid numeric;
  opening jsonb;
  req jsonb;
  idem uuid:=gen_random_uuid();
  returned jsonb;
  ccy bigint:=erp.base_currency_id();
begin
  if has_function_privilege('anon','public.save_stock_adjustment(bigint,jsonb,jsonb,timestamptz)','execute')
     or has_function_privilege('anon','public.post_stock_adjustment(bigint)','execute')
     or has_function_privilege('anon','public.stock_adjustment_balances(bigint)','execute')
     or has_function_privilege('anon','public.stock_adjustment_movements(bigint)','execute') then
    raise exception 'anon execute granted';
  end if;
  select t.id,t.branch_id,a.account_id into strict terminal,b,cash_account
    from public.pos_terminals t cross join lateral erp.pos_tender_accounts(t.id) a
    where t.is_active and a.currency_id=ccy and a.account_type='CASH' order by t.id limit 1;
  select a.account_id into strict bank from erp.pos_tender_accounts(terminal) a
    where a.currency_id=ccy and a.account_type='BANK';
  select jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'amount','100') order by a.currency_id)
    into opening from erp.pos_tender_accounts(terminal) a where a.account_type='CASH';
  if b is null then raise exception 'Test branch required'; end if;
  insert into public.warehouses(branch_id,code,name) values(b,tag,tag) returning id into wh;
  insert into public.roles(code,name) values(tag,tag) returning id into fixture_role;
  insert into public.role_permissions(role_id,permission_id)
    select fixture_role,id from public.permissions where code in ('inventory.view','inventory.adjust','costs.view','sales.create','sales.post','sales.return','sales.view','parties.view','finance.payments','pos.session','reconcile.cash');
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
  insert into public.user_pos_terminals(user_id,pos_terminal_id,is_default) values(u,terminal,true);
  select id,party_id into strict customer,customer_party from public.customers where is_active order by id limit 1;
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
  perform public.post_sale(sale_doc);
  select total_amount into strict paid from public.sales where id=sale_doc;
  insert into public.payments(branch_id,party_id,payment_type,payment_context,payment_date,status)
    values(b,customer_party,'CUSTOMER_RECEIPT','REGULAR_PAYMENT',now(),'DRAFT') returning id into source_payment;
  insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,direction,line_type,payment_method)
    values(source_payment,bank,ccy,paid,'IN','PAYMENT','BANK_TRANSFER') returning id into source_line;
  insert into public.payment_allocations(payment_id,payment_line_id,party_id,sale_id,debt_currency_id,
    source_currency_id,settled_amount,source_amount,exchange_rate,allocation_type)
    values(source_payment,source_line,customer_party,sale_doc,ccy,ccy,paid,paid,1,'DEBT');
  perform public.post_payment(source_payment);
  cashier_session:=(public.pos_open_shift(gen_random_uuid(),terminal,opening)->>'session_id')::bigint;
  req:=jsonb_build_object('request_id',idem,'sale_id',sale_doc,'warehouse_id',wh,'refund_method','CASH_REFUND',
    'items',jsonb_build_array(jsonb_build_object('sale_item_id',sale_line,'quantity',1,
      'condition','SELLABLE','reason',tag,'restock',true)));
  begin
    perform public.create_and_post_sales_return(req);
    raise exception 'Cash refund succeeded without a session';
  exception when sqlstate 'ERP22' then null;
  end;
  req:=req||jsonb_build_object('session_id',cashier_session);
  returned:=public.create_and_post_sales_return(req);
  return_doc:=(returned->>'return_id')::bigint;
  refund:=(returned->>'payment_id')::bigint;
  if public.create_and_post_sales_return(req) is distinct from returned then raise exception 'Cash refund retry changed reply'; end if;
  reset role;
  if (select status from public.sales_returns where id=return_doc) is distinct from 'POSTED'
     or (select count(*) from public.sales_returns where sale_id=sale_doc)<>1
     or (select count(*) from public.financial_transactions f where f.reference_type='PAYMENT'
          and f.reference_id=refund and f.financial_account_id=cash_account and f.pos_session_id=cashier_session
          and f.direction='OUT' and f.amount=paid)<>1
     or erp.pos_expected_for_account(cashier_session,cash_account) is distinct from (100-paid) then
    raise exception 'Cash refund was not atomic, replay-safe or assigned to the correct drawer';
  end if;
end $$;
select 'CAT10_CASH_REFUND_DRAWER_AND_REPLAY_PASS' as outcome;
rollback;
