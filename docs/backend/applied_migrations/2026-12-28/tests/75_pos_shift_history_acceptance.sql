-- Approved test database only: rollback-only, no durable test documents.
begin;
set local lock_timeout='4s';
set local statement_timeout='55s';
create function pg_temp.drawer_actor(p_role bigint,p_branch bigint,p_terminal bigint)
returns uuid language plpgsql as $$
declare
  actor uuid:=gen_random_uuid();
  tag text:='pos-drawer-'||actor::text;
  party_id bigint;
  employee_id bigint;
begin
  insert into auth.users(id,email,aud,role)
  values(actor,tag||'@example.invalid','authenticated','authenticated');
  insert into public.parties(party_type,name) values('PERSON',tag) returning id into party_id;
  insert into public.employees(party_id,branch_id) values(party_id,p_branch) returning id into employee_id;
  insert into public.users(id,employee_id,username,email)
  values(actor,employee_id,'td_'||replace(actor::text,'-',''),tag||'@example.invalid');
  insert into public.user_roles(user_id,role_id) values(actor,p_role);
  insert into public.user_branch_access(user_id,branch_id,can_view,can_operate)
  values(actor,p_branch,true,true);
  if p_terminal is not null then
    insert into public.user_pos_terminals(user_id,pos_terminal_id,is_default)
    values(actor,p_terminal,true);
  end if;
  return actor;
end $$;

create function pg_temp.drawer_jwt(p_actor uuid) returns void language sql as $$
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
create function pg_temp.t75_terminal(p_source bigint,p_branch bigint,p_tag text)
returns bigint language plpgsql as $$
declare box bigint; ca bigint; term bigint; wh bigint; a record;
begin
  select w.id into strict wh from public.warehouses w where w.branch_id=p_branch
    and w.is_active and w.is_sellable order by w.id limit 1;
  insert into public.cashboxes(branch_id,name,code) values(p_branch,p_tag,p_tag) returning id into box;
  for a in select t.currency_id,f.gl_account_id from erp.pos_tender_accounts(p_source) t
    join public.financial_accounts f on f.id=t.account_id where t.account_type='CASH'
  loop
    insert into public.cashbox_accounts(cashbox_id,currency_id) values(box,a.currency_id) returning id into ca;
    insert into public.financial_accounts(name,type,currency_id,branch_id,cashbox_account_id,gl_account_id)
      values(p_tag,'CASH',a.currency_id,p_branch,ca,a.gl_account_id);
  end loop;
  insert into public.pos_terminals(branch_id,name,code,cashbox_id,default_warehouse_id)
    values(p_branch,p_tag,p_tag,box,wh) returning id into term;
  return term;
end $$;

do $test$
<<t75>>
declare
  tag text:='T75_'||left(replace(gen_random_uuid()::text,'-',''),12);
  source public.pos_terminals;
  branch_id bigint; other_branch bigint; terminal_id bigint; outside_terminal bigint;
  cashier_role bigint; manager_role bigint; accountant_role bigint;
  own_user uuid; coworker uuid; outsider uuid; manager uuid; accountant uuid;
  own_shift bigint; other_shift bigint; outside_shift bigint;
  local_day date:=erp.local_date(); opening jsonb; outside_opening jsonb;
  page jsonb; counts jsonb; attempt uuid:=gen_random_uuid(); cash_currency bigint:=erp.base_currency_id();
  cash_account bigint; category_id bigint; expense_id bigint; party_id bigint; customer_id bigint;
  sale_id bigint; sale_line bigint; variant_id bigint; warehouse_id bigint;
  payment_id bigint; payment_line bigint; amount numeric; returned jsonb; refund_id bigint;
  local_receipt numeric; expected_amount numeric;
  fn text;
begin
  perform erp.assert_period_open(local_day);
  select * into strict source from public.pos_terminals t
    where t.is_active and (select count(*) from erp.pos_tender_accounts(t.id) where account_type='CASH')>=2
    order by t.id limit 1;
  branch_id:=source.branch_id;
  select b.id into strict other_branch from public.branches b where b.id<>branch_id and b.is_active
    and exists(select 1 from public.warehouses w where w.branch_id=b.id and w.is_active and w.is_sellable)
    order by b.id limit 1;
  select id into strict cashier_role from public.roles where code='CASHIER' and is_active;
  select id into strict manager_role from public.roles where code='MANAGER' and is_active;
  select id into strict accountant_role from public.roles where code='ACCOUNTANT' and is_active;
  terminal_id:=pg_temp.t75_terminal(source.id,branch_id,tag);
  outside_terminal:=pg_temp.t75_terminal(source.id,other_branch,tag||'O');
  select t.default_warehouse_id into warehouse_id from public.pos_terminals t where t.id=terminal_id;
  select jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'amount','100') order by a.currency_id)
    into opening from erp.pos_tender_accounts(terminal_id) a where a.account_type='CASH';
  select jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'amount','100') order by a.currency_id)
    into outside_opening from erp.pos_tender_accounts(outside_terminal) a where a.account_type='CASH';
  select a.account_id into strict cash_account from erp.pos_tender_accounts(terminal_id) a
    where a.account_type='CASH' and a.currency_id=cash_currency;
  select k.id into strict category_id from public.expense_categories k where k.is_active and k.gl_account_id is not null order by k.id limit 1;

  own_user:=pg_temp.drawer_actor(cashier_role,branch_id,terminal_id);
  coworker:=pg_temp.drawer_actor(cashier_role,branch_id,terminal_id);
  outsider:=pg_temp.drawer_actor(cashier_role,other_branch,outside_terminal);
  manager:=pg_temp.drawer_actor(manager_role,branch_id,null);
  accountant:=pg_temp.drawer_actor(accountant_role,branch_id,null);
  foreach fn in array array['public.pos_shift_history(jsonb)','public.pos_shift_history_options(text,text,integer)',
     'public.pos_shift_history_entry(bigint)','public.pos_closed_shift_detail(bigint)']
  loop
    if has_function_privilege('anon',fn,'execute') or not has_function_privilege('authenticated',fn,'execute') then
      raise exception 'Unexpected RPC privilege: %',fn;
    end if;
  end loop;
  if has_function_privilege('authenticated','erp.pos_history_rows()','execute') then raise exception 'Internal projection exposed'; end if;

  perform pg_temp.drawer_jwt(outsider); set local role authenticated;
  outside_shift:=(public.pos_open_shift(gen_random_uuid(),outside_terminal,outside_opening)->>'session_id')::bigint;
  reset role;
  perform pg_temp.drawer_jwt(coworker); set local role authenticated;
  other_shift:=(public.pos_open_shift(gen_random_uuid(),terminal_id,opening)->>'session_id')::bigint;
  reset role;
  perform pg_temp.drawer_jwt(own_user); set local role authenticated;
  own_shift:=(public.pos_open_shift(gen_random_uuid(),terminal_id,opening)->>'session_id')::bigint;
  page:=public.pos_shift_history(jsonb_build_object('cashier_id',own_user,'terminal_id',terminal_id,
    'from',local_day,'through',local_day,'status','OPEN','limit',1));
  if page->>'total_count' is distinct from '1' or page#>>'{rows,0,pos_session_id}' is distinct from own_shift::text
    or page#>>'{rows,0,can_view_balances}' is distinct from 'false' or (page#>'{rows,0}') ? 'expected' then raise exception 'Own scoped history failed'; end if;
  if public.pos_shift_history_entry(other_shift)<>'{}'::jsonb or public.pos_shift_history_entry(outside_shift)<>'{}'::jsonb
    or public.pos_shift_history_options('cashier','',0)->>'total_count' is distinct from '1' then raise exception 'Cashier history leak'; end if;
  begin perform public.pos_shift_balances(own_shift); raise exception 'Blind count leak'; exception when sqlstate 'ERP16' then null; end;
  begin perform public.pos_closed_shift_detail(own_shift); raise exception 'Open shift Z accepted'; exception when sqlstate 'ERP22' then null; end;
  begin perform public.pos_closed_shift_detail(other_shift); raise exception 'Foreign Z accepted'; exception when sqlstate 'ERP16' then null; end;
  begin perform public.pos_shift_history('{"sort":"invalid"}'); raise exception 'Invalid sort accepted'; exception when sqlstate 'ERP22' then null; end;
  begin perform public.pos_shift_history_options('invalid','',0); raise exception 'Invalid selector accepted'; exception when sqlstate 'ERP22' then null; end;
  insert into public.expenses(branch_id,expense_category_id,amount,currency_id,exchange_rate,financial_account_id,expense_date,status,reference_number)
    values(branch_id,category_id,10,cash_currency,1,cash_account,now(),'DRAFT',tag) returning id into expense_id;
  perform public.pos_post_expense(own_shift,expense_id);
  reset role;

  -- Post a real sale in the authorized branch, collect its full native debt
  -- into this shift, and return half through the existing atomic refund RPC.
  -- Synthetic stock receipt/party/document; no existing customer used.
  select v.id into strict variant_id from public.product_variants v where v.is_active order by v.id limit 1;
  insert into public.parties(party_type,name) values('PERSON',tag||'-customer') returning id into party_id;
  insert into public.customers(party_id) values(party_id) returning id into customer_id;
  perform erp.sys_begin();
  perform erp.stock_move(variant_id,warehouse_id,'OPENING',30,1,cash_currency,'OPENING_STOCK',null,null,now(),'Rollback 75 fixture stock');
  perform set_config('erp.system_post','off',true);
  sale_id:=pg_temp.sales_return_test_sale(branch_id,warehouse_id,variant_id,cash_currency,customer_id,2,20,0,null);
  select s.total_amount into strict amount from public.sales s where s.id=sale_id;
  select i.id into strict sale_line from public.sale_items i where i.sale_id=t75.sale_id;
  insert into public.payments(branch_id,party_id,pos_session_id,payment_type,payment_context,payment_date,status)
    values(branch_id,party_id,own_shift,'CUSTOMER_RECEIPT','REGULAR_PAYMENT',now(),'DRAFT') returning id into payment_id;
  insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,direction,line_type,payment_method,exchange_rate)
    values(payment_id,cash_account,cash_currency,amount,'IN','PAYMENT','CASH',1) returning id into payment_line;
  insert into public.payment_allocations(payment_id,payment_line_id,party_id,sale_id,debt_currency_id,source_currency_id,settled_amount,source_amount,allocation_type)
    values(payment_id,payment_line,party_id,sale_id,cash_currency,cash_currency,amount,amount,'DEBT');
  set local role authenticated;
  perform public.post_payment(payment_id);
  returned:=public.create_and_post_sales_return(jsonb_build_object('request_id',gen_random_uuid(),'sale_id',sale_id,
    'warehouse_id',warehouse_id,'refund_method','CASH_REFUND','session_id',own_shift,
    'items',jsonb_build_array(jsonb_build_object('sale_item_id',sale_line,'quantity','1','condition','SELLABLE','reason','75 rollback fixture','restock',true))));
  refund_id:=(returned->>'return_id')::bigint;
  reset role;
  if refund_id is null or not exists(select 1 from public.sales_returns sr where sr.id=refund_id and sr.status='POSTED') then raise exception 'Refund not posted'; end if;
  select sum(f.amount) into local_receipt from public.financial_transactions f where f.pos_session_id=own_shift and f.reference_id=payment_id and f.transaction_type='PAYMENT' and f.direction='IN';
  expected_amount:=erp.pos_expected_for_account(own_shift,cash_account);
  if local_receipt is distinct from amount or expected_amount is distinct from 100+amount-10-amount/2 then raise exception 'Ledger fixture mismatch'; end if;

  perform pg_temp.drawer_jwt(manager); set local role authenticated;
  page:=public.pos_shift_history(jsonb_build_object('terminal_id',terminal_id,'status','OPEN','limit',1,'offset',1));
  if page->>'total_count' is distinct from '2' or jsonb_array_length(page->'rows')<>1
    or public.pos_shift_history_entry(outside_shift)<>'{}'::jsonb
    or public.pos_shift_history_entry(own_shift)->>'can_view_balances' is distinct from 'true'
    or public.pos_shift_history_options('terminal',tag,0)->>'total_count' is distinct from '1' then raise exception 'Manager scope/page/options mismatch'; end if;
  page:=public.pos_shift_balances(own_shift);
  if page->>'session_id' is distinct from own_shift::text or jsonb_array_length(page->'lines')<>2
    or not exists(select 1 from jsonb_array_elements(page->'lines') e where (e->>'currency_id')::bigint=cash_currency
      and (e->>'expected')::numeric=expected_amount and jsonb_typeof(e->'expected')='string') then raise exception 'X projection mismatch'; end if;
  begin perform public.pos_shift_balances(outside_shift); raise exception 'Cross-branch X exposed'; exception when sqlstate 'ERP16' then null; end;
  reset role;
  perform pg_temp.drawer_jwt(accountant); set local role authenticated;
  if public.pos_shift_history_entry(own_shift)->>'can_view_balances' is distinct from 'true' then raise exception 'Accountant scope failed'; end if;
  if public.pos_shift_history_entry(outside_shift)<>'{}'::jsonb then raise exception 'Accountant foreign scope leak'; end if;
  reset role;

  perform pg_temp.drawer_jwt(own_user);
  select jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'counted_amount',erp.pos_expected_for_account(own_shift,a.account_id)::text))
    into counts from erp.pos_cash_accounts_to_count(own_shift,terminal_id) a;
  set local role authenticated;
  counts:=public.pos_expected_cash(own_shift,counts,attempt);
  perform public.pos_close_shift(own_shift,counts,attempt);
  page:=public.pos_closed_shift_detail(own_shift);
  if page#>>'{session,status}' is distinct from 'CLOSED' or page#>>'{session,can_view_balances}' is distinct from 'false'
    or jsonb_array_length(page->'opening')<>2 or jsonb_array_length(page->'reconciliations')<>2
    or jsonb_typeof(page#>'{opening,0,amount}') is distinct from 'string'
    or not exists(select 1 from jsonb_array_elements(page->'receipts') e where (e->>'currency_id')::bigint=cash_currency and (e->>'amount')::numeric=amount and jsonb_typeof(e->'amount')='string')
    or not exists(select 1 from jsonb_array_elements(page->'returns') e where (e->>'currency_id')::bigint=cash_currency and (e->>'amount')::numeric=amount/2)
    or not exists(select 1 from jsonb_array_elements(page->'expenses') e where (e->>'currency_id')::bigint=cash_currency and (e->>'amount')::numeric=10)
    or not exists(select 1 from jsonb_array_elements(page->'reconciliations') e where (e->>'currency_id')::bigint=cash_currency and (e->>'expected')::numeric=expected_amount and (e->>'difference')::numeric=0)
    or not exists(select 1 from jsonb_array_elements(page->'documents') e where e->>'type'='RETURN' and (e->>'id')::bigint=refund_id)
    or not exists(select 1 from jsonb_array_elements(page->'documents') e where e->>'type'='EXPENSE' and (e->>'id')::bigint=expense_id)
    then raise exception 'Z projection mismatch: %',page; end if;
  reset role;
  perform pg_temp.drawer_jwt(coworker); set local role authenticated;
  begin perform public.pos_closed_shift_detail(own_shift); raise exception 'Foreign closed projection exposed'; exception when sqlstate 'ERP16' then null; end;
  reset role;
  perform pg_temp.drawer_jwt(manager); set local role authenticated;
  page:=public.pos_closed_shift_detail(own_shift);
  if page#>>'{session,status}' is distinct from 'CLOSED' then raise exception 'Manager Z denied'; end if;
  begin perform public.pos_shift_balances(own_shift); raise exception 'Closed X accepted'; exception when sqlstate 'ERP22' then null; end;
  reset role;
end $test$;
rollback;
select '75 acceptance passed; synthetic fixtures rolled back' result;
