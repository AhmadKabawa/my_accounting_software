-- Run only against an isolated disposable test database AFTER approving 57.
-- Supply fixtures via the settings below in the same SQL connection.
-- They must be an assigned authorized cashier without an open shift, a
-- terminal with two working CASH currency accounts, open fiscal period,
-- priced published variant in terminal warehouse with >= 3 available units,
-- positive price in the main cash currency, and active credit customer.
-- SELECT set_config('pos.test.user','<cashier uuid>',false);
-- SELECT set_config('pos.test.terminal','<terminal id>',false);
-- SELECT set_config('pos.test.variant','<variant id>',false);
-- SELECT set_config('pos.test.list','<price-list id>',false);
-- SELECT set_config('pos.test.customer','<customer id>',false);
-- SELECT set_config('pos.test.other_cashier','<other authorized user uuid>',false);
begin;
create function pg_temp.pos_test_payment_failure() returns trigger
language plpgsql as $$
begin
  if new.status='POSTED' and current_setting('pos.test.fail_payment',true)='on' then
    raise exception 'POS_TEST_PAYMENT_FAILURE';
  end if;
  return new;
end $$;
create trigger trg_pos_test_payment_failure before update on public.payments
  for each row execute function pg_temp.pos_test_payment_failure();
do $$
declare
  u uuid:=nullif(current_setting('pos.test.user',true),'')::uuid;
  other_user uuid:=nullif(current_setting('pos.test.other_cashier',true),'')::uuid;
  v_terminal bigint:=nullif(current_setting('pos.test.terminal',true),'')::bigint;
  v_variant bigint:=nullif(current_setting('pos.test.variant',true),'')::bigint;
  v_list bigint:=nullif(current_setting('pos.test.list',true),'')::bigint;
  v_customer bigint:=nullif(current_setting('pos.test.customer',true),'')::bigint;
  wh bigint; cur bigint; cash bigint; foreign_cur bigint; foreign_cash bigint;
  v_session bigint; opening jsonb; h jsonb; items jsonb; tenders jsonb; change jsonb;
  draft jsonb; receipt jsonb; retry jsonb; counts jsonb; plan jsonb; closed jsonb;
  sale_uuid uuid:=gen_random_uuid(); invalid_uuid uuid:=gen_random_uuid(); credit_uuid uuid:=gen_random_uuid();
  shift_uuid uuid:=gen_random_uuid(); foreign_amount numeric; foreign_settled numeric; total numeric;
  failed boolean; before_stock numeric; a record; f record; recon_id bigint;
begin
  if u is null or other_user is null or v_terminal is null or v_variant is null or v_list is null or v_customer is null then
    raise exception 'Provide all disposable POS test fixtures; refusing to auto-select production records';
  end if;
  for f in select p.oid,p.proname from pg_proc p join pg_namespace n on n.oid=p.pronamespace
    where n.nspname='public' and p.proname in ('pos_open_shift','pos_opening_currencies','pos_save_draft',
      'pos_checkout','pos_checkout_status','pos_payment_preview','pos_payment_accounts','pos_expected_cash',
      'pos_cash_currencies','pos_close_shift','pos_read_draft','pos_discard_draft','pos_refresh_draft_prices',
      'pos_reverse_reconciliation','pos_shift_summary','pos_catalog_lookup','pos_held_drafts',
      'pos_customer_search','pos_sale_policy','pos_customer_context','pos_reconciliations') loop
    if has_function_privilege('anon',f.oid,'execute') or
       not has_function_privilege('authenticated',f.oid,'execute') then raise exception 'bad grants: %',f.proname; end if;
  end loop;
  if has_table_privilege('authenticated','erp.pos_checkout_requests','select') then
    raise exception 'checkout request table exposed';
  end if;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);
  perform set_config('request.jwt.claim.sub',u::text,true);
  select default_warehouse_id into wh from public.pos_terminals where id=v_terminal;
  select currency_id into cur from public.price_lists where id=v_list;
  select account_id into cash from public.pos_opening_currencies(v_terminal) where currency_id=cur;
  select account_id,currency_id into foreign_cash,foreign_cur
    from public.pos_opening_currencies(v_terminal) where currency_id<>cur limit 1;
  if cash is null or foreign_cash is null then raise exception 'two configured cash accounts required'; end if;
  select jsonb_agg(jsonb_build_object('currency_id',currency_id,'amount','10000'))
    into opening from public.pos_opening_currencies(v_terminal);
  select (public.pos_open_shift(shift_uuid,v_terminal,opening)->>'session_id')::bigint into v_session;
  if (public.pos_open_shift(shift_uuid,v_terminal,opening)->>'session_id')::bigint<>v_session then
    raise exception 'opening retry duplicated shift';
  end if;
  failed:=false;
  begin
    perform public.pos_open_shift(gen_random_uuid(),v_terminal,opening);
  exception when others then if sqlerrm<>'ERP22' then raise; end if; failed:=true; end;
  if not failed then raise exception 'second open shift accepted'; end if;

  h:=jsonb_build_object('price_list_id',v_list,'currency_id',cur,'discount','0');
  items:=jsonb_build_array(jsonb_build_object('variant_id',v_variant,'warehouse_id',wh,'quantity','1','discount','0'));
  draft:=public.pos_save_draft(v_session,sale_uuid,h,items);
  if not exists(select 1 from public.pos_held_drafts(v_session) where uuid=sale_uuid) then
    raise exception 'held draft lookup did not include saved document';
  end if;
  if (public.pos_customer_context(v_session,v_customer,cur)->>'id')::bigint<>v_customer then
    raise exception 'customer context mismatch';
  end if;
  if draft->'items'->0 ? 'unit_cost' then raise exception 'cost disclosed'; end if;
  if (public.pos_read_draft(v_session,sale_uuid)->>'id')<>(draft->>'id') then
    raise exception 'could not resume draft';
  end if;

  failed:=false;
  begin
    perform public.pos_save_draft(v_session,invalid_uuid,h,items||jsonb_build_array(
      jsonb_build_object('variant_id',v_variant,'warehouse_id',wh,'quantity','-1')));
  exception when others then if sqlerrm<>'ERP22' then raise; end if; failed:=true; end;
  if not failed or exists(select 1 from public.sales where uuid=invalid_uuid) then
    raise exception 'draft save did not roll back';
  end if;
  total:=(draft->>'total_amount')::numeric;
  if total<=0 then raise exception 'positive price fixture needed'; end if;
  select quantity_on_hand into before_stock from public.inventory_balances b
    where b.warehouse_id=wh and b.variant_id=v_variant;

  -- Insufficient anonymous payment must leave the DRAFT and stock unchanged.
  failed:=false;
  begin
    perform public.pos_checkout(v_session,sale_uuid,h,items,'[]',null,total,false);
  exception when others then if sqlerrm<>'ERP22' then raise; end if; failed:=true; end;
  if not failed or (select doc_status from public.sales where uuid=sale_uuid)<>'DRAFT'
     or (select quantity_on_hand from public.inventory_balances b where b.warehouse_id=wh and b.variant_id=v_variant)<>before_stock then
    raise exception 'anonymous unpaid sale or partial mutation';
  end if;
  -- Simulate a failure late in payment posting via a test-only transactional
  -- trigger installed by the fixture runner below (not part of migration 57).
  -- First exercise both currencies, with foreign-currency change against its
  -- cash parent. Choose a foreign contribution that settles below invoice.
  foreign_amount:=1;
  plan:=public.pos_payment_preview(v_session,cur,jsonb_build_array(
    jsonb_build_object('account_id',foreign_cash,'method','CASH','amount',foreign_amount::text)),null);
  foreign_settled:=(plan->>'paid')::numeric;
  if foreign_settled<=0 or foreign_settled>=total then
    raise exception 'fixture must permit a positive foreign tender of 1 below sale total';
  end if;
  tenders:=jsonb_build_array(
    jsonb_build_object('account_id',cash,'method','CASH','amount',(total-foreign_settled)::text),
    jsonb_build_object('account_id',foreign_cash,'method','CASH','amount',(foreign_amount+1)::text));
  change:=jsonb_build_object('account_id',foreign_cash,'parent_index',1,'amount','1');

  -- A forced exception at payment transition proves post_sale and cash
  -- movement rollback in the same transaction. Trigger created by test only.
  perform set_config('pos.test.fail_payment','on',true);
  failed:=false;
  begin
    perform public.pos_checkout(v_session,sale_uuid,h,items,tenders,change,total,false);
  exception when others then if sqlerrm<>'POS_TEST_PAYMENT_FAILURE' then raise; end if; failed:=true; end;
  perform set_config('pos.test.fail_payment','off',true);
  if not failed or (select doc_status from public.sales where uuid=sale_uuid)<>'DRAFT'
     or exists(select 1 from erp.pos_checkout_requests where uuid=sale_uuid)
     or (select quantity_on_hand from public.inventory_balances b where b.warehouse_id=wh and b.variant_id=v_variant)<>before_stock then
    raise exception 'late payment failure did not roll back';
  end if;

  receipt:=public.pos_checkout(v_session,sale_uuid,h,items,tenders,change,total,false);
  retry:=public.pos_checkout(v_session,sale_uuid,h,items,tenders,change,total,false);
  if receipt is distinct from retry or receipt is distinct from public.pos_checkout_status(sale_uuid)
      or receipt->>'payment_status'<>'PAID' or (receipt->>'remaining')::numeric<>0
      or receipt ? 'cogs_base' or (select count(*) from public.sales where uuid=sale_uuid)<>1 then
    raise exception 'checkout receipt or idempotency failed';
  end if;
  if (select count(*) from public.payments where id=(receipt->>'payment_id')::bigint and status='POSTED')<>1
      or (select quantity_on_hand from public.inventory_balances b where b.warehouse_id=wh and b.variant_id=v_variant)<>before_stock-1 then
    raise exception 'payment or stock effect incorrect';
  end if;
  failed:=false;
  begin
    perform public.pos_checkout(v_session,sale_uuid,h,items,'[]',null,total,false);
  exception when others then if sqlerrm<>'ERP22' then raise; end if; failed:=true; end;
  if not failed then raise exception 'changed checkout payload accepted'; end if;

  -- Credit and ownership.
  h:=h||jsonb_build_object('customer_id',v_customer,'due_date',current_date+7);
  draft:=public.pos_save_draft(v_session,credit_uuid,h,items);
  receipt:=public.pos_checkout(v_session,credit_uuid,h,items,'[]',null,(draft->>'total_amount')::numeric,true);
  if receipt->>'payment_status'<>'UNPAID' or (receipt->>'remaining')::numeric<=0 then
    raise exception 'credit sale not recorded';
  end if;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',other_user,'role','authenticated')::text,true);
  perform set_config('request.jwt.claim.sub',other_user::text,true);
  failed:=false;
  begin perform public.pos_checkout_status(sale_uuid);
  exception when others then if sqlerrm<>'ERP16' then raise; end if; failed:=true; end;
  if not failed then raise exception 'foreign receipt leaked'; end if;
  failed:=false;
  begin perform public.pos_save_draft(v_session,gen_random_uuid(),h,items);
  exception when others then if sqlerrm<>'ERP16' then raise; end if; failed:=true; end;
  if not failed then raise exception 'foreign cashier draft accepted'; end if;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);
  perform set_config('request.jwt.claim.sub',u::text,true);

  -- Bogus expected cash cannot be inserted, and a count lacking a currency
  -- cannot reveal expectations or close. Derive reviewed counts from ledger.
  failed:=false;
  begin
    insert into public.cash_reconciliations(financial_account_id,pos_session_id,count_date,
      expected_amount,counted_amount,difference_amount,reason)
      values(cash,v_session,now(),-123,1,124,'test falsification');
  exception when others then if sqlerrm<>'ERP22' then raise; end if; failed:=true; end;
  if not failed then raise exception 'fabricated expected amount accepted'; end if;
  failed:=false;
  begin perform public.pos_expected_cash(v_session,'[]');
  exception when others then if sqlerrm<>'ERP12' then raise; end if; failed:=true; end;
  if not failed then raise exception 'incomplete count accepted'; end if;
  select jsonb_agg(jsonb_build_object('currency_id',currency_id,'counted_amount',
     (erp.pos_expected_for_account(v_session,account_id)-case when account_id=cash then 1 else 0 end)::text))
    into counts from public.pos_cash_currencies(v_session);
  plan:=public.pos_expected_cash(v_session,counts);
  select jsonb_agg(e||jsonb_build_object('reason','isolated test count')) into counts from jsonb_array_elements(plan) e;
  closed:=public.pos_close_shift(v_session,counts);
  if closed->>'status'<>'CLOSED' or not exists(select 1 from public.cash_reconciliations
    where pos_session_id=v_session and difference_amount=-1 and status='POSTED') then
    raise exception 'cash close failed';
  end if;
  if (select count(*) from public.financial_transactions where pos_session_id=v_session
     and transaction_type='CASH_DIFFERENCE' and direction='OUT' and amount=1)<>1 then
    raise exception 'cash difference not booked';
  end if;
end $$;
rollback;
