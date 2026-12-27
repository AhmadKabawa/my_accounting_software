-- Optional test-project fixture factory. Run inside the same rollback
-- transaction as 59_sales_history_returns_tests.sql. No real actor is reused.
create function pg_temp.sales_return_test_actor(p_role bigint,p_branch bigint)
returns uuid language plpgsql as $$
declare u uuid:=gen_random_uuid(); p bigint; e bigint; label text:='sr59-'||u::text;
begin
  insert into auth.users(id,email,aud,role)
    values(u,label||'@example.invalid','authenticated','authenticated');
  insert into public.parties(party_type,name) values('PERSON',label) returning id into p;
  insert into public.employees(party_id) values(p) returning id into e;
  insert into public.users(id,employee_id,username,email)
    values(u,e,'sr59_'||replace(u::text,'-',''),label||'@example.invalid');
  insert into public.user_roles(user_id,role_id) values(u,p_role);
  if p_branch is not null then
    insert into public.user_branch_access(user_id,branch_id,can_view,can_operate)
      values(u,p_branch,true,true);
  end if;
  return u;
end $$;

create function pg_temp.sales_return_test_jwt(p_actor uuid)
returns void language sql as $$
  select set_config('request.jwt.claim.sub',p_actor::text,true),
    set_config('request.jwt.claims',jsonb_build_object('sub',p_actor,'role','authenticated')::text,true)
$$;

create function pg_temp.sales_return_test_sale(p_branch bigint,p_wh bigint,p_variant bigint,
  p_currency bigint,p_customer bigint,p_qty numeric,p_price numeric,p_discount numeric,p_tax bigint)
returns bigint language plpgsql as $$
declare v_sale bigint;
begin
  insert into public.sales(branch_id,customer_id,channel,sale_date,invoice_number,currency_id,
    exchange_rate,discount,total_amount,created_by)
  values(p_branch,p_customer,'ONLINE',now(),'',p_currency,1,p_discount,0,auth.uid())
  returning id into v_sale;
  insert into public.sale_items(sale_id,variant_id,warehouse_id,quantity,list_price,
    list_price_currency_id,unit_price,total_price,tax_rate_id)
  values(v_sale,p_variant,p_wh,p_qty,p_price,p_currency,p_price,0,p_tax);
  perform public.post_sale(v_sale);
  perform set_config('erp.system_post','off',true);
  return v_sale;
end $$;

do $$
declare
  t public.pos_terminals;
  role_cash bigint; role_finance bigint; actor uuid; no_shift uuid; forbidden uuid; finance uuid;
  v_party bigint; v_customer bigint; v_tax bigint; v_variant bigint; v_account bigint;
  v_session bigint; v_sale bigint; v_credit bigint; v_anonymous bigint; v_other bigint;
  v_currency bigint:=erp.base_currency_id(); v_opening jsonb; v_amount numeric;
  v_payment bigint; v_line bigint; v_tag text:=replace(gen_random_uuid()::text,'-','');
begin
  select * into strict t from public.pos_terminals
    where id=current_setting('sales.test.terminal')::bigint and is_active;
  -- Use the specified test terminal, but create fresh users, documents and
  -- shift. All inserts, opening stock and balances belong to this transaction.
  select min(v.id) into v_variant from public.product_variants v where v.is_active;
  if v_variant is null or t.default_warehouse_id is null then
    raise exception 'Fixture requires an active variant and a default selling warehouse';
  end if;
  select account_id into strict v_account from erp.pos_tender_accounts(t.id)
    where currency_id=v_currency and account_type='CASH';
  insert into public.roles(code,name) values('T59C_'||left(v_tag,12),'Test sales returns')
    returning id into role_cash;
  insert into public.roles(code,name) values('T59F_'||left(v_tag,12),'Test sale funding')
    returning id into role_finance;
  insert into public.role_permissions(role_id,permission_id)
    select role_cash,id from public.permissions where code in
    ('sales.view','sales.return','sales.post','sales.discount','discount.exceptional','pos.session','reconcile.cash');
  insert into public.role_permissions(role_id,permission_id)
    select role_finance,id from public.permissions where code='finance.payments';

  actor:=pg_temp.sales_return_test_actor(role_cash,t.branch_id);
  no_shift:=pg_temp.sales_return_test_actor(role_cash,t.branch_id);
  forbidden:=pg_temp.sales_return_test_actor(role_cash,null);
  finance:=pg_temp.sales_return_test_actor(role_finance,t.branch_id);
  insert into public.user_pos_terminals(user_id,pos_terminal_id,is_default)
    values(actor,t.id,true);
  insert into public.parties(party_type,name) values('PERSON','sr59-customer-'||v_tag)
    returning id into v_party;
  insert into public.customers(party_id) values(v_party) returning id into v_customer;
  insert into public.tax_rates(code,name,rate,is_inclusive)
    values('T59_'||left(v_tag,12),'Test 10 percent',10,false) returning id into v_tax;

  perform pg_temp.sales_return_test_jwt(actor);
  select jsonb_agg(jsonb_build_object('currency_id',currency_id,'amount','10000'))
    into v_opening from erp.pos_tender_accounts(t.id) where account_type='CASH';
  v_session:=(public.pos_open_shift(gen_random_uuid(),t.id,v_opening)->>'session_id')::bigint;
  perform erp.sys_begin();
  perform erp.stock_move(v_variant,t.default_warehouse_id,'OPENING',30,1,v_currency,
    'OPENING_STOCK',null,null,now(),'Rollback fixture stock');
  perform set_config('erp.system_post','off',true);

  -- 3 × 4 + 1.20 tax − 3.19 invoice discount = 10.01. Separate returns
  -- must settle at 3.34, 3.33, 3.34 and reverse 0.40 tax on each unit.
  v_sale:=pg_temp.sales_return_test_sale(t.branch_id,t.default_warehouse_id,v_variant,
    v_currency,v_customer,3,4,3.19,v_tax);
  v_credit:=pg_temp.sales_return_test_sale(t.branch_id,t.default_warehouse_id,v_variant,
    v_currency,v_customer,2,3,0,null);
  v_anonymous:=pg_temp.sales_return_test_sale(t.branch_id,t.default_warehouse_id,v_variant,
    v_currency,null,1,2,0,null);
  v_other:=pg_temp.sales_return_test_sale(t.branch_id,t.default_warehouse_id,v_variant,
    v_currency,v_customer,1,2,0,null);
  perform pg_temp.sales_return_test_jwt(finance);

  select total_amount into strict v_amount from public.sales where id=v_sale;
  if v_amount<>10.01 then raise exception 'fixture total must be 10.01, got %',v_amount; end if;
  insert into public.payments(branch_id,party_id,payment_type,payment_date)
    values(t.branch_id,v_party,'CUSTOMER_RECEIPT',now()) returning id into v_payment;
  insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,
    direction,line_type,payment_method,exchange_rate)
    values(v_payment,v_account,v_currency,v_amount,'IN','PAYMENT','CASH',1) returning id into v_line;
  insert into public.payment_allocations(payment_id,payment_line_id,party_id,sale_id,
    debt_currency_id,source_currency_id,settled_amount,source_amount,allocation_type)
    values(v_payment,v_line,v_party,v_sale,v_currency,v_currency,v_amount,v_amount,'DEBT');
  perform public.post_payment(v_payment);
  perform set_config('erp.system_post','off',true);

  perform set_config('sales.test.actor',actor::text,true);
  perform set_config('sales.test.no_shift_actor',no_shift::text,true);
  perform set_config('sales.test.forbidden_actor',forbidden::text,true);
  perform set_config('sales.test.session',v_session::text,true);
  perform set_config('sales.test.cash_sale',v_sale::text,true);
  perform set_config('sales.test.credit_sale',v_credit::text,true);
  perform set_config('sales.test.anonymous_sale',v_anonymous::text,true);
  perform set_config('sales.test.no_damage_sale',v_other::text,true);
  perform set_config('sales.test.synthetic','on',true);
end $$;
