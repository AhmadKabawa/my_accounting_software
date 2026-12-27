-- Run in a disposable test database or the owner's explicitly approved
-- target inside a single rollback transaction. Do not commit fixtures.
-- Set pos.test.contract_only=on to run ONLY fixture-independent checks.
-- Default is the complete suite and deliberately fails if fixtures are absent.
-- Supply fixtures via the settings below in the same SQL connection.
-- They must be an assigned authorized cashier without an open shift, a
-- terminal with two working CASH currency accounts, open fiscal period,
-- priced published variant in terminal warehouse with >= 3 available units,
-- positive price in the base cash currency, historical approved foreign FX,
-- and active credit customer.
-- SELECT set_config('pos.test.user','<cashier uuid>',false);
-- SELECT set_config('pos.test.terminal','<terminal id>',false);
-- SELECT set_config('pos.test.variant','<variant id>',false);
-- SELECT set_config('pos.test.list','<price-list id>',false);
-- SELECT set_config('pos.test.customer','<customer id>',false);
-- SELECT set_config('pos.test.other_cashier','<other authorized user uuid>',false);
begin;
do $$
declare f record; actual integer;
begin
  if to_regclass('erp.pos_count_attempts') is null or
     to_regprocedure('public.pos_catalog_facets(bigint,bigint)') is null or
     to_regprocedure('public.pos_checkout(bigint,uuid,jsonb,jsonb,jsonb,jsonb,numeric,boolean,jsonb)') is null or
     to_regprocedure('public.pos_remaining_tender(bigint,uuid,jsonb,bigint,text)') is null then
    raise exception 'POS cash count, facets or quoted payment contract missing';
  end if;
  if has_table_privilege('authenticated','erp.pos_count_attempts','SELECT,INSERT,UPDATE,DELETE')
     or has_table_privilege('anon','erp.pos_count_attempts','SELECT,INSERT,UPDATE,DELETE') then
    raise exception 'count attempt table exposed';
  end if;
  select count(*) into actual from pg_policies
    where policyname='pos_blind_read_v57' and permissive='RESTRICTIVE';
  if actual<>9 then raise exception 'missing restrictive read policies: %',actual; end if;
  if to_regprocedure('public.pos_expected_cash(bigint,jsonb)') is not null
     or to_regprocedure('public.pos_close_shift(bigint,jsonb)') is not null
     or to_regprocedure('public.pos_checkout(bigint,uuid,jsonb,jsonb,jsonb,jsonb,numeric,boolean)') is not null then
    raise exception 'legacy bypass RPC still exists';
  end if;
  for f in select p.oid,p.proname from pg_proc p join pg_namespace n on n.oid=p.pronamespace
    where n.nspname='public' and p.proname ~ '^pos_' loop
    if has_function_privilege('anon',f.oid,'execute') or
       not has_function_privilege('authenticated',f.oid,'execute') then
      raise exception 'bad grants: %',f.proname;
    end if;
  end loop;
end $$;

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
  quoted jsonb; stale jsonb; first_plan jsonb;
  old_quote_at timestamptz; missing_quote_at timestamptz; foreign_unit numeric;
  quote_rate numeric; change_amount numeric; old_plan jsonb; foreign_drawer_limit numeric;
  attempt uuid:=gen_random_uuid(); recount uuid:=gen_random_uuid();
begin
  if current_setting('pos.test.contract_only',true)='on' then return; end if;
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
  if cash is null or foreign_cash is null or cur<>erp.base_currency_id() then
    raise exception 'base invoice and two configured cash accounts required';
  end if;
  select jsonb_agg(jsonb_build_object('currency_id',currency_id,'amount','10000'))
    into opening from public.pos_opening_currencies(v_terminal);
  select (public.pos_open_shift(shift_uuid,v_terminal,opening)->>'session_id')::bigint into v_session;
  if (public.pos_open_shift(shift_uuid,v_terminal,opening)->>'session_id')::bigint<>v_session then
    raise exception 'opening retry duplicated shift';
  end if;
  failed:=false;
  begin
    perform public.pos_open_shift(gen_random_uuid(),v_terminal,opening);
  exception when others then if sqlstate<>'ERP22' then raise; end if; failed:=true; end;
  if not failed then raise exception 'second open shift accepted'; end if;

  h:=jsonb_build_object('price_list_id',v_list,'currency_id',cur,'discount','0');
  items:=jsonb_build_array(jsonb_build_object('variant_id',v_variant,'warehouse_id',wh,'quantity','1','discount','0'));
  draft:=public.pos_save_draft(v_session,sale_uuid,h,items);
  if not exists(select 1 from public.pos_held_drafts(v_session) where uuid=sale_uuid) then
    raise exception 'held draft lookup did not include saved document';
  end if;
  if not (public.pos_catalog_facets(v_session,v_list) ?& array['colors','sizes','category_ids']) then
    raise exception 'independent facets missing';
  end if;
  if (public.pos_customer_context(v_session,v_customer,cur)->>'id')::bigint<>v_customer
     or jsonb_typeof(public.pos_customer_context(v_session,v_customer,cur)->'balances')<>'array' then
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
  exception when others then if sqlstate<>'ERP22' then raise; end if; failed:=true; end;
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
    quoted:=public.pos_payment_preview(v_session,cur,'[]',null,sale_uuid)->'plan';
    perform public.pos_checkout(v_session,sale_uuid,h,items,'[]',null,total,false,quoted);
  exception when others then if sqlstate<>'ERP22' then raise; end if; failed:=true; end;
  if not failed or (select doc_status from public.sales where uuid=sale_uuid)<>'DRAFT'
     or (select quantity_on_hand from public.inventory_balances b where b.warehouse_id=wh and b.variant_id=v_variant)<>before_stock then
    raise exception 'anonymous unpaid sale or partial mutation';
  end if;
  -- Simulate a failure late in payment posting via a test-only transactional
  -- trigger installed by the fixture runner below (not part of migration 57).
  -- Exercise both currencies using the configured foreign currency precision.
  -- One native unit (e.g. 1 SYP) can round to zero in the invoice currency.
  select greatest(0.0001::numeric,power(10::numeric,-decimal_places)),
    round(greatest(1::numeric,coalesce(rounding_increment,0)),4)
    into foreign_unit,change_amount from public.currencies where id=foreign_cur;
  quote_rate:=(erp.fx_operational_conversion(foreign_cur,cur,now(),
    (select branch_id from public.pos_terminals where id=v_terminal),'RECEIPT')->>'rate')::numeric;
  foreign_amount:=round(ceil((total/2)/quote_rate/foreign_unit)*foreign_unit,4);
  foreign_drawer_limit:=10000+foreign_amount+change_amount;
  plan:=public.pos_payment_preview(v_session,cur,jsonb_build_array(
    jsonb_build_object('account_id',foreign_cash,'method','CASH','amount',foreign_amount::text)),null,sale_uuid);
  foreign_settled:=(plan->>'paid')::numeric;
  if foreign_settled<=0 or foreign_settled>=total then
    raise exception 'fixture must permit a positive foreign tender below sale total';
  end if;
  -- Two currencies in one sale. Change is in a different currency from
  -- the cash parent; book FX determines parent deduction.
  tenders:=jsonb_build_array(
    jsonb_build_object('account_id',cash,'method','CASH','amount',
      round(total-foreign_settled+round(change_amount*erp.resolve_rate(foreign_cur,null,now())/
        erp.resolve_rate(cur,null,now()),4),4)::text),
    jsonb_build_object('account_id',foreign_cash,'method','CASH','amount',foreign_amount::text));
  change:=jsonb_build_object('account_id',foreign_cash,'parent_index',0,'amount',change_amount::text);
  quoted:=public.pos_payment_preview(v_session,cur,tenders,change,sale_uuid)->'plan';
  if (quoted->>'paid')::numeric<>total then raise exception 'cross-currency change plan mismatch'; end if;
  -- A changed quoted rate must be rejected without posting, even when the
  -- invoice total and user-entered tender amounts are unchanged.
  stale:=jsonb_set(quoted,'{tenders,0,settlement_rate}','"9999999999"');
  failed:=false;
  begin
    perform public.pos_checkout(v_session,sale_uuid,h,items,tenders,change,total,false,stale);
  exception when others then if sqlstate<>'ERP22' then raise; end if; failed:=true; end;
  if not failed then raise exception 'changed quote accepted'; end if;

  -- Historical approved rates exercise an actual changed server quote
  -- without editing exchange_rates in the live team database. Require
  -- an earlier canonical quote for the foreign currency fixture.
  select max(r.rate_date) into old_quote_at from public.exchange_rates r
    where r.is_approved and r.from_currency_id=erp.base_currency_id()
      and r.to_currency_id=foreign_cur and r.rate_date<(
        select max(q.rate_date) from public.exchange_rates q
          where q.is_approved and q.from_currency_id=erp.base_currency_id()
            and q.to_currency_id=foreign_cur and q.rate_date<=now());
  if old_quote_at is null then raise exception 'fixture requires historical approved foreign quote'; end if;
  old_plan:=erp.pos_plan_payment(v_terminal,v_session,cur,tenders,change,old_quote_at);
  if old_plan is not distinct from quoted then
    raise exception 'fixture requires a changed approved quote';
  end if;
  failed:=false;
  begin
    perform public.pos_checkout(v_session,sale_uuid,h,items,tenders,change,total,false,old_plan);
  exception when others then
    if sqlstate<>'ERP22' or sqlerrm<>'Payment quote changed; review before confirming' then raise; end if;
    failed:=true;
  end;
  if not failed then raise exception 'historical quote accepted at current rate'; end if;

  -- Before the first approved quote the planner must reject rather than
  -- substituting a rate. Check SQLSTATE, not SQLERRM (localized message).
  select min(rate_date)-interval '1 second' into missing_quote_at
    from public.exchange_rates where is_approved;
  failed:=false;
  begin
    perform erp.pos_plan_payment(v_terminal,v_session,cur,
      jsonb_build_array(jsonb_build_object('account_id',foreign_cash,
        'method','CASH','amount',foreign_amount::text)),null,missing_quote_at);
  exception when others then if sqlstate<>'ERP15' then raise; end if; failed:=true; end;
  if not failed then raise exception 'missing FX accepted'; end if;
  -- A valid native foreign tender is an exact solution to its own settled
  -- remainder. The remaining RPC may choose another equivalent minor unit.
  plan:=public.pos_remaining_tender(v_session,sale_uuid,jsonb_build_array(
    jsonb_build_object('account_id',cash,'method','CASH','amount',round(total-foreign_settled,4)::text)),
    foreign_cash,'CASH');
  if (plan->'plan'->>'paid')::numeric<>total or (plan->>'settled')::numeric<>foreign_settled then
    raise exception 'foreign remainder quote mismatch';
  end if;
  failed:=false;
  begin
    perform public.pos_payment_preview(v_session,cur,jsonb_build_array(
      jsonb_build_object('account_id',cash,'method','CASH','amount',
        (total+round(foreign_drawer_limit*erp.resolve_rate(foreign_cur,null,now())/
          erp.resolve_rate(cur,null,now()),4))::text),
      jsonb_build_object('account_id',foreign_cash,'method','CASH','amount',foreign_amount::text)),
      jsonb_build_object('account_id',foreign_cash,'parent_index',0,'amount',foreign_drawer_limit::text),sale_uuid);
  exception when others then if sqlstate<>'ERP22' then raise; end if; failed:=true; end;
  if not failed then raise exception 'insufficient foreign drawer was accepted'; end if;

  -- A forced exception at payment transition proves post_sale and cash
  -- movement rollback in the same transaction. Trigger created by test only.
  perform set_config('pos.test.fail_payment','on',true);
  failed:=false;
  begin
    perform public.pos_checkout(v_session,sale_uuid,h,items,tenders,change,total,false,quoted);
  exception when others then if sqlerrm<>'POS_TEST_PAYMENT_FAILURE' then raise; end if; failed:=true; end;
  perform set_config('pos.test.fail_payment','off',true);
  if not failed or (select doc_status from public.sales where uuid=sale_uuid)<>'DRAFT'
     or exists(select 1 from erp.pos_checkout_requests where uuid=sale_uuid)
     or (select quantity_on_hand from public.inventory_balances b where b.warehouse_id=wh and b.variant_id=v_variant)<>before_stock then
    raise exception 'late payment failure did not roll back';
  end if;

  receipt:=public.pos_checkout(v_session,sale_uuid,h,items,tenders,change,total,false,quoted);
  retry:=public.pos_checkout(v_session,sale_uuid,h,items,tenders,change,total,false,quoted);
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
    perform public.pos_checkout(v_session,sale_uuid,h,items,'[]',null,total,false,quoted);
  exception when others then if sqlstate<>'ERP22' then raise; end if; failed:=true; end;
  if not failed then raise exception 'changed checkout payload accepted'; end if;

  -- Credit and ownership.
  h:=h||jsonb_build_object('customer_id',v_customer,'due_date',current_date+7);
  draft:=public.pos_save_draft(v_session,credit_uuid,h,items);
  quoted:=public.pos_payment_preview(v_session,cur,'[]',null,credit_uuid)->'plan';
  receipt:=public.pos_checkout(v_session,credit_uuid,h,items,'[]',null,(draft->>'total_amount')::numeric,true,quoted);
  if receipt->>'payment_status'<>'UNPAID' or (receipt->>'remaining')::numeric<=0 then
    raise exception 'credit sale not recorded';
  end if;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',other_user,'role','authenticated')::text,true);
  perform set_config('request.jwt.claim.sub',other_user::text,true);
  failed:=false;
  begin perform public.pos_checkout_status(sale_uuid);
  exception when others then if sqlstate<>'ERP16' then raise; end if; failed:=true; end;
  if not failed then raise exception 'foreign receipt leaked'; end if;
  failed:=false;
  begin perform public.pos_save_draft(v_session,gen_random_uuid(),h,items);
  exception when others then if sqlstate<>'ERP16' then raise; end if; failed:=true; end;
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
  exception when others then if sqlstate<>'ERP22' then raise; end if; failed:=true; end;
  if not failed then raise exception 'fabricated expected amount accepted'; end if;
  failed:=false;
  begin perform public.pos_expected_cash(v_session,'[]',attempt);
  exception when others then if sqlstate<>'ERP12' then raise; end if; failed:=true; end;
  if not failed then raise exception 'incomplete count accepted'; end if;
  select jsonb_agg(jsonb_build_object('currency_id',currency_id,'counted_amount',
     (erp.pos_expected_for_account(v_session,account_id)-case when account_id=cash then 1 else 0 end)::text))
    into counts from public.pos_cash_currencies(v_session);
  if public.pos_shift_summary(v_session)->'tenders' is distinct from 'null'::jsonb then
    raise exception 'summary leaked prior to first count';
  end if;
  -- Actually exercise table policies as authenticated, not merely JWT claims
  -- while retaining the database owner role.
  set local role authenticated;
  if exists(select 1 from public.payments where pos_session_id=v_session)
     or exists(select 1 from public.financial_transactions where pos_session_id=v_session) then
    raise exception 'uncounted shift exposed direct financial data';
  end if;
  reset role;
  failed:=false;
  begin perform public.pos_close_shift(v_session,counts,attempt);
  exception when others then if sqlstate<>'ERP22' then raise; end if; failed:=true; end;
  if not failed then raise exception 'closed before recording a count'; end if;
  first_plan:=public.pos_expected_cash(v_session,counts,attempt);
  if public.pos_expected_cash(v_session,counts,attempt) is distinct from first_plan then
    raise exception 'count retry changed evidence';
  end if;
  failed:=false;
  begin perform public.pos_expected_cash(v_session,counts,recount);
  exception when others then if sqlstate<>'ERP22' then raise; end if; failed:=true; end;
  if not failed then raise exception 'recount without reason accepted'; end if;
  plan:=public.pos_expected_cash(v_session,counts,recount,'test recount');
  if (select count(*) from erp.pos_count_attempts where session_id=v_session)<>2
     or (select review from erp.pos_count_attempts where attempt_uuid=attempt) is distinct from first_plan then
    raise exception 'first count lost or overwritten';
  end if;
  select jsonb_agg(e||jsonb_build_object('reason','isolated test count')) into counts from jsonb_array_elements(plan) e;
  closed:=public.pos_close_shift(v_session,counts,recount);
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
