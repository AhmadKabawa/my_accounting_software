-- Pending 80 rollback-only regression. Use approved test project or isolated database.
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
  values(p_branch,p_customer,'ONLINE',now(),'',p_currency,erp.resolve_rate(p_currency,null,now()),p_discount,0,auth.uid())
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
<<t80>>
declare
  tag text:='T80_'||left(replace(gen_random_uuid()::text,'-',''),12);
  source public.pos_terminals;
  branch_id bigint; other_branch bigint; terminal_id bigint; outside_terminal bigint;
  cashier_role bigint; accountant_role bigint; own_user uuid; coworker uuid; outsider uuid; accountant uuid;
  own_shift bigint; other_shift bigint; outside_shift bigint;
  opening jsonb; outside_opening jsonb; page jsonb; counts jsonb; attempt uuid:=gen_random_uuid();
  cash_currency bigint:=erp.base_currency_id(); foreign_currency bigint;
  cash_account bigint; foreign_account bigint; other_account bigint;
  party_id bigint; customer_id bigint; unknown_party bigint; unknown_customer bigint;
  sale_id bigint; second_sale bigint; foreign_sale bigint; sale_line bigint; variant_id bigint; warehouse_id bigint;
  prior_payment bigint; prior_line bigint;
  req jsonb; foreign_req jsonb; result jsonb; foreign_result jsonb; request_uuid uuid:=gen_random_uuid();
  foreign_uuid uuid:=gen_random_uuid(); payment_id bigint; foreign_payment bigint; journal_id bigint;
  expected numeric; fn text;
begin
  perform erp.assert_period_open(erp.local_date());
  select * into strict source from public.pos_terminals t
    where t.is_active and (select count(*) from erp.pos_tender_accounts(t.id) where account_type='CASH')>=2
    order by t.id limit 1;
  branch_id:=source.branch_id;
  select b.id into strict other_branch from public.branches b where b.id<>branch_id and b.is_active
    and exists(select 1 from public.warehouses w where w.branch_id=b.id and w.is_active and w.is_sellable)
    order by b.id limit 1;
  select id into strict cashier_role from public.roles where code='CASHIER' and is_active;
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
  select a.account_id,a.currency_id into strict foreign_account,foreign_currency from erp.pos_tender_accounts(terminal_id) a
    where a.account_type='CASH' and a.currency_id<>cash_currency order by a.currency_id limit 1;
  select a.account_id into strict other_account from erp.pos_tender_accounts(outside_terminal) a
    where a.account_type='CASH' and a.currency_id=cash_currency;
  own_user:=pg_temp.drawer_actor(cashier_role,branch_id,terminal_id);
  coworker:=pg_temp.drawer_actor(cashier_role,branch_id,terminal_id);
  outsider:=pg_temp.drawer_actor(cashier_role,other_branch,outside_terminal);
  accountant:=pg_temp.drawer_actor(accountant_role,branch_id,null);
  foreach fn in array array['public.pos_collection_customers(bigint,text,integer)','public.pos_collection_context(bigint,bigint)',
    'public.pos_collection_status(uuid)','public.pos_post_collection(jsonb)']
  loop
    if has_function_privilege('anon',fn,'execute') or not has_function_privilege('authenticated',fn,'execute') then raise exception 'Unexpected RPC grants: %',fn; end if;
  end loop;
  if has_table_privilege('authenticated','erp.pos_collection_requests','SELECT') or has_function_privilege('authenticated','erp.pos_collection_debts(bigint,bigint,bigint)','execute') then raise exception 'Private collection data exposed'; end if;

  perform pg_temp.drawer_jwt(outsider); set local role authenticated;
  outside_shift:=(public.pos_open_shift(gen_random_uuid(),outside_terminal,outside_opening)->>'session_id')::bigint; reset role;
  perform pg_temp.drawer_jwt(coworker); set local role authenticated;
  other_shift:=(public.pos_open_shift(gen_random_uuid(),terminal_id,opening)->>'session_id')::bigint; reset role;
  perform pg_temp.drawer_jwt(own_user); set local role authenticated;
  own_shift:=(public.pos_open_shift(gen_random_uuid(),terminal_id,opening)->>'session_id')::bigint; reset role;

  select v.id into strict variant_id from public.product_variants v where v.is_active order by v.id limit 1;
  insert into public.parties(party_type,name) values('PERSON',tag||'-customer') returning id into party_id;
  insert into public.customers(party_id) values(party_id) returning id into customer_id;
  insert into public.parties(party_type,name) values('PERSON',tag||'-unknown') returning id into unknown_party;
  insert into public.customers(party_id) values(unknown_party) returning id into unknown_customer;
  perform erp.sys_begin();
  perform erp.stock_move(variant_id,warehouse_id,'OPENING',30,1,cash_currency,'OPENING_STOCK',null,null,now(),'Rollback 80 fixture stock');
  perform set_config('erp.system_post','off',true);
  sale_id:=pg_temp.sales_return_test_sale(branch_id,warehouse_id,variant_id,cash_currency,customer_id,2,50,0,null);
  second_sale:=pg_temp.sales_return_test_sale(branch_id,warehouse_id,variant_id,cash_currency,customer_id,1,40,0,null);
  foreign_sale:=pg_temp.sales_return_test_sale(branch_id,warehouse_id,variant_id,foreign_currency,customer_id,2,1000,0,null);
  select i.id into strict sale_line from public.sale_items i where i.sale_id=t80.sale_id;
  -- Prior ordinary finance receipt, then customer-credit return.
  perform pg_temp.drawer_jwt(accountant);
  insert into public.payments(branch_id,party_id,payment_type,payment_context,payment_date,status)
    values(branch_id,party_id,'CUSTOMER_RECEIPT','REGULAR_PAYMENT',now(),'DRAFT') returning id into prior_payment;
  insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,direction,line_type,payment_method)
    values(prior_payment,cash_account,cash_currency,20,'IN','PAYMENT','CASH') returning id into prior_line;
  insert into public.payment_allocations(payment_id,payment_line_id,party_id,sale_id,debt_currency_id,source_currency_id,settled_amount,source_amount,allocation_type)
    values(prior_payment,prior_line,party_id,sale_id,cash_currency,cash_currency,20,20,'DEBT');
  perform public.post_payment(prior_payment);
  perform set_config('erp.system_post','off',true);
  perform pg_temp.drawer_jwt(own_user);
  set local role authenticated;
  perform public.create_and_post_sales_return(jsonb_build_object('request_id',gen_random_uuid(),'sale_id',sale_id,
    'warehouse_id',warehouse_id,'refund_method','CUSTOMER_CREDIT',
    'items',jsonb_build_array(jsonb_build_object('sale_item_id',sale_line,'quantity','1','condition','SELLABLE','reason','80 rollback fixture','restock',true))));
  page:=public.pos_collection_customers(own_shift,tag,0);
  if jsonb_array_length(page->'rows')<>1 or page#>>'{rows,0,id}' is distinct from customer_id::text or page->>'has_more' is distinct from 'false' then raise exception 'Search scope incorrect'; end if;
  page:=public.pos_collection_context(own_shift,customer_id);
  if jsonb_array_length(page->'currencies')<>2 or page ? 'expected' or page ? 'balance'
    or not exists(select 1 from jsonb_array_elements(page->'currencies') e where (e->>'currency_id')::bigint=cash_currency and (e->>'amount')::numeric=70 and jsonb_typeof(e->'amount')='string')
    or not exists(select 1 from jsonb_array_elements(page->'currencies') e where (e->>'currency_id')::bigint=foreign_currency and (e->>'amount')::numeric=2000) then raise exception 'Correct return-net native debt missing: %',page; end if;
  begin perform public.pos_collection_context(own_shift,unknown_customer); raise exception 'Unscoped customer allowed'; exception when sqlstate 'ERP22' then null; end;
  req:=jsonb_build_object('request_id',request_uuid,'session_id',own_shift,'customer_id',customer_id,'currency_id',cash_currency,'account_id',cash_account,'amount','35');
  if public.pos_collection_status(request_uuid)->>'status' is distinct from 'NOT_FOUND' then raise exception 'Unknown UUID not empty'; end if;
  begin perform public.pos_post_collection(req||'{"amount":"71"}'::jsonb); raise exception 'Overpayment accepted'; exception when sqlstate 'ERP22' then null; end;
  begin perform public.pos_post_collection(req||jsonb_build_object('account_id',other_account)); raise exception 'Foreign drawer accepted'; exception when sqlstate 'ERP22' then null; end;
  begin perform public.pos_post_collection(req||jsonb_build_object('account_id',foreign_account)); raise exception 'Wrong currency accepted'; exception when sqlstate 'ERP22' then null; end;
  result:=public.pos_post_collection(req);
  if result->>'status' is distinct from 'POSTED' or result ? 'expected'
    or result is distinct from public.pos_post_collection(req)
    or result is distinct from public.pos_collection_status(request_uuid)
    or jsonb_array_length(result->'allocations')<>2
    or result#>>'{allocations,0,sale_id}' is distinct from sale_id::text
    or (result#>>'{allocations,0,amount}')::numeric<>30
    or (result#>>'{allocations,1,amount}')::numeric<>5 then raise exception 'Base allocation/idempotency mismatch: %',result; end if;
  payment_id:=(result->>'payment_id')::bigint;
  journal_id:=(result->>'journal_id')::bigint;
  begin perform public.pos_post_collection(req||'{"amount":"36"}'::jsonb); raise exception 'Changed payload reuse accepted'; exception when sqlstate 'ERP22' then null; end;
  foreign_req:=jsonb_build_object('request_id',foreign_uuid,'session_id',own_shift,'customer_id',customer_id,
    'currency_id',foreign_currency,'account_id',foreign_account,'amount','1000');
  foreign_result:=public.pos_post_collection(foreign_req);
  foreign_payment:=(foreign_result->>'payment_id')::bigint;
  if foreign_result->>'status' is distinct from 'POSTED' or (foreign_result->>'amount')::numeric<>1000 then raise exception 'Foreign-native payment failed'; end if;
  page:=public.pos_collection_context(own_shift,customer_id);
  if not exists(select 1 from jsonb_array_elements(page->'currencies') e where (e->>'currency_id')::bigint=cash_currency and (e->>'amount')::numeric=35)
    or not exists(select 1 from jsonb_array_elements(page->'currencies') e where (e->>'currency_id')::bigint=foreign_currency and (e->>'amount')::numeric=1000) then raise exception 'Remaining after collection incorrect'; end if;
  reset role;
  if (select count(*) from erp.pos_collection_requests r where r.actor=own_user)<>2
    or (select count(*) from public.financial_transactions f where f.reference_id=payment_id and f.transaction_type='PAYMENT' and f.pos_session_id=own_shift and f.amount=35 and f.direction='IN')<>1
    or (select count(*) from public.financial_transactions f where f.reference_id=foreign_payment and f.transaction_type='PAYMENT' and f.pos_session_id=own_shift and f.amount=1000 and f.direction='IN')<>1
    or erp.pos_expected_for_account(own_shift,cash_account) is distinct from 135
    or erp.pos_expected_for_account(own_shift,foreign_account) is distinct from 1100
    or erp.pos_expected_for_account(other_shift,cash_account) is distinct from 100
    or not exists(select 1 from public.journal_entry_lines l where l.journal_entry_id=t80.journal_id and l.currency_id=cash_currency and l.debit=35)
    or (select coalesce(sum(l.debit_base-l.credit_base),0) from public.journal_entry_lines l where l.journal_entry_id=t80.journal_id)<>0 then raise exception 'Ledger/journal/shift attribution mismatch'; end if;

  perform pg_temp.drawer_jwt(coworker); set local role authenticated;
  if public.pos_collection_status(request_uuid)->>'status' is distinct from 'NOT_FOUND' then raise exception 'Other cashier replay leak'; end if;
  begin perform public.pos_post_collection(req); raise exception 'Foreign cashier collection accepted'; exception when sqlstate 'ERP16' then null; end;
  reset role;
  perform pg_temp.drawer_jwt(outsider); set local role authenticated;
  if jsonb_array_length(public.pos_collection_customers(outside_shift,tag,0)->'rows')<>0 then raise exception 'Outside branch debtor leakage'; end if;
  begin perform public.pos_collection_context(outside_shift,customer_id); raise exception 'Outside branch customer debt exposed'; exception when sqlstate 'ERP22' then null; end;
  reset role;
  perform pg_temp.drawer_jwt(accountant); set local role authenticated;
  begin perform public.pos_collection_context(own_shift,customer_id); raise exception 'Non-POS role allowed'; exception when sqlstate 'ERP16' then null; end;
  reset role;
  perform pg_temp.drawer_jwt(own_user);
  select jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'counted_amount',erp.pos_expected_for_account(own_shift,a.account_id)::text))
    into counts from erp.pos_cash_accounts_to_count(own_shift,terminal_id) a;
  set local role authenticated;
  counts:=public.pos_expected_cash(own_shift,counts,attempt);
  perform public.pos_close_shift(own_shift,counts,attempt);
  if public.pos_collection_status(request_uuid) is distinct from result
    or public.pos_post_collection(req) is distinct from result then raise exception 'Recovery after close failed'; end if;
  begin perform public.pos_post_collection(req||jsonb_build_object('request_id',gen_random_uuid())); raise exception 'Closed shift collection accepted'; exception when sqlstate 'ERP22' then null; end;
  -- Cancel an unresolved immutable request after close. A delayed post must never create a payment.
  foreign_req:=req||jsonb_build_object('request_id',gen_random_uuid());
  if public.pos_cancel_collection(foreign_req)->>'status' is distinct from 'CANCELLED'
    or public.pos_collection_status((foreign_req->>'request_id')::uuid)->>'status' is distinct from 'CANCELLED'
    or public.pos_post_collection(foreign_req)->>'status' is distinct from 'CANCELLED'
    or public.pos_cancel_collection(req) is distinct from result then raise exception 'Cancellation tombstone/replay failed'; end if;
  begin perform public.pos_post_collection(foreign_req||'{"amount":"36"}'::jsonb); raise exception 'Cancelled UUID changed payload accepted'; exception when sqlstate 'ERP22' then null; end;
  page:=public.pos_closed_shift_detail(own_shift);
  if not exists(select 1 from jsonb_array_elements(page->'receipts') e where (e->>'currency_id')::bigint=cash_currency and (e->>'amount')::numeric=35)
    or not exists(select 1 from jsonb_array_elements(page->'receipts') e where (e->>'currency_id')::bigint=foreign_currency and (e->>'amount')::numeric=1000) then raise exception 'Z failed to account for collections'; end if;
  reset role;

  -- Reversal is a separate authorized accounting operation, never a retry.
  perform pg_temp.drawer_jwt(accountant); set local role authenticated;
  perform public.reverse_payment(payment_id,'80 rollback test reversal');
  reset role;
  perform pg_temp.drawer_jwt(own_user); set local role authenticated;
  if public.pos_collection_status(request_uuid)->>'status' is distinct from 'REVERSED'
    or public.pos_post_collection(req)->>'status' is distinct from 'REVERSED' then raise exception 'Reversed receipt retry reposted or misrepresented'; end if;
  reset role;
end $test$;
rollback;
select '80 collection acceptance passed; pending migration not installed' result;
