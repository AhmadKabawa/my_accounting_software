-- Run on the approved Supabase test project in a single connection.
begin;

set local lock_timeout = '4s';
set local statement_timeout = '35s';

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

create function pg_temp.drawer_expense(p_branch bigint,p_category bigint,p_account bigint,p_currency bigint)
returns jsonb language plpgsql as $$
declare expense_id bigint;
begin
  insert into public.expenses(branch_id,expense_category_id,amount,currency_id,
    exchange_rate,financial_account_id,expense_date,status)
  values(p_branch,p_category,10,p_currency,1,p_account,now(),'DRAFT')
  returning id into expense_id;
  return public.post_expense(expense_id);
end $$;

create function pg_temp.drawer_advance_voucher(
  p_branch bigint,p_party bigint,p_type text,p_currency bigint,p_cash bigint,p_bank bigint
) returns bigint language plpgsql as $$
declare
  pay_id bigint;
  line_id bigint;
  account_id bigint;
  amount numeric;
  direction text:=case p_type when 'CUSTOMER_RECEIPT' then 'IN' else 'OUT' end;
begin
  insert into public.payments(branch_id,party_id,payment_type,payment_context,payment_date,status)
  values(p_branch,p_party,p_type,'ADVANCE_PAYMENT',now(),'DRAFT') returning id into pay_id;
  foreach account_id in array array[p_cash,p_bank] loop
    amount:=case when account_id=p_cash then 10 else 4 end;
    insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,direction,line_type,payment_method)
    values(pay_id,account_id,p_currency,amount,direction,'PAYMENT',
      case when account_id=p_cash then 'CASH' else 'BANK_TRANSFER' end)
    returning id into line_id;
    insert into public.payment_allocations(payment_id,payment_line_id,party_id,debt_currency_id,
      source_currency_id,settled_amount,source_amount,exchange_rate,allocation_type)
    values(pay_id,line_id,p_party,p_currency,p_currency,amount,amount,1,'ADVANCE');
  end loop;
  perform public.post_payment(pay_id);
  return pay_id;
end $$;

do $test$
<<drawer_test>>
declare
  v_role bigint;
  cashier uuid;
  coworker uuid;
  accountant uuid;
  terminal_id bigint;
  v_branch bigint;
  cash_id bigint;
  bank_id bigint;
  base_currency bigint:=erp.base_currency_id();
  category_id bigint;
  category_gl bigint;
  cash_gl bigint;
  opening jsonb;
  session_id bigint;
  coworker_session bigint;
  v_counts jsonb;
  review jsonb;
  attempt uuid:=gen_random_uuid();
  recount_attempt uuid:=gen_random_uuid();
  details text;
  result jsonb;
  expense_id bigint;
  posted_journal bigint;
  reversal_id bigint;
  reversal_journal bigint;
  transfer_id bigint;
  pay_id bigint;
  v_party bigint;
  v_employee bigint;
  accrual_id bigint;
  payroll_id bigint;
  advance_id bigint;
  type text;
  cash_amount numeric;
begin
  perform erp.assert_period_open(erp.local_date());
  select t.id,t.branch_id,a.account_id into strict terminal_id,v_branch,cash_id
  from public.pos_terminals t cross join lateral erp.pos_tender_accounts(t.id) a
  where t.is_active and a.account_type='CASH' and a.currency_id=base_currency
  order by t.id limit 1;
  select a.account_id into strict bank_id from erp.pos_tender_accounts(terminal_id) a
  where a.account_type='BANK' and a.currency_id=base_currency;
  select id,gl_account_id into strict category_id,category_gl from public.expense_categories
  where is_active and gl_account_id is not null order by id limit 1;
  select gl_account_id into strict cash_gl from public.financial_accounts where id=cash_id;
  select jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'amount','100') order by a.currency_id)
  into opening from erp.pos_tender_accounts(terminal_id) a where a.account_type='CASH';

  insert into public.roles(code,name)
  values('TD_'||left(replace(gen_random_uuid()::text,'-',''),16),'POS drawer regression')
  returning id into v_role;
  insert into public.role_permissions(role_id,permission_id)
  select v_role,p.id from public.permissions p where p.code in
    ('pos.session','reconcile.cash','finance.expenses','finance.payments','finance.manage',
     'accounting.manage','accounting.post','payment.cancel');

  cashier:=pg_temp.drawer_actor(v_role,v_branch,terminal_id);
  coworker:=pg_temp.drawer_actor(v_role,v_branch,terminal_id);
  accountant:=pg_temp.drawer_actor(v_role,v_branch,null);
  perform pg_temp.drawer_jwt(coworker);
  coworker_session:=(public.pos_open_shift(gen_random_uuid(),terminal_id,opening)->>'session_id')::bigint;
  perform pg_temp.drawer_jwt(cashier);
  session_id:=(public.pos_open_shift(gen_random_uuid(),terminal_id,opening)->>'session_id')::bigint;

  if has_table_privilege('authenticated','erp.pos_count_attempts','SELECT')
     or has_function_privilege('authenticated','erp.pos_cash_movement_count(bigint)','EXECUTE') then
    raise exception 'Cash count evidence was exposed';
  end if;
  set local role authenticated;
  if (public.pos_shift_summary(session_id)->>'count_recorded')::boolean is distinct from false then
    raise exception 'A fresh shift must begin blind';
  end if;
  reset role;

  select jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'counted_amount','100'))
  into v_counts from erp.pos_cash_accounts_to_count(session_id,terminal_id) a;
  review:=public.pos_expected_cash(session_id,v_counts,attempt);

  result:=pg_temp.drawer_expense(v_branch,category_id,cash_id,base_currency);
  expense_id:=(result->>'expense_id')::bigint;
  posted_journal:=(result->>'journal_id')::bigint;
  if erp.pos_expected_for_account(session_id,cash_id) is distinct from 90
     or erp.pos_expected_for_account(coworker_session,cash_id) is distinct from 100
     or not exists(select 1 from public.financial_transactions f where f.source_expense_id=expense_id
       and f.pos_session_id=session_id and f.direction='OUT' and f.amount=10) then
    raise exception 'Expense did not debit only the posting cashier shift by 10';
  end if;
  if (select count(*) from public.journal_entry_lines where journal_entry_id=posted_journal)<>2
     or not exists(select 1 from public.journal_entry_lines where journal_entry_id=posted_journal
       and gl_account_id=category_gl and currency_id=base_currency and debit=10 and debit_base=10)
     or not exists(select 1 from public.journal_entry_lines where journal_entry_id=posted_journal
       and gl_account_id=cash_gl and currency_id=base_currency and credit=10 and credit_base=10) then
    raise exception 'Expense journal posting changed';
  end if;
  begin
    perform public.pos_close_shift(session_id,review,attempt);
    raise exception 'Close accepted the count taken before the expense';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics details=pg_exception_detail;
    if details is distinct from 'POS_RECOUNT_REQUIRED' then raise; end if;
  end;

  perform pg_temp.drawer_jwt(accountant);
  if not exists(select 1 from public.list_expenses_for_review(v_branch) r
    where r.expense_id=drawer_test.expense_id and r.pos_session_id=session_id and r.review_status='PENDING') then
    raise exception 'Linked cashier expense was missing from S65';
  end if;
  result:=public.reverse_expense(expense_id,'Rollback-only expense reversal');
  reversal_id:=(result->>'reversal_expense_id')::bigint;
  reversal_journal:=(result->>'reversal_journal_id')::bigint;
  if erp.pos_expected_for_account(session_id,cash_id) is distinct from 100
     or not exists(select 1 from public.financial_transactions f where f.source_expense_id=reversal_id
       and f.pos_session_id=session_id and f.direction='IN' and f.amount=10)
     or not exists(select 1 from public.journal_entries j where j.id=reversal_journal and j.reversal_of_id=posted_journal)
     or exists(
       select gl_account_id,currency_id,debit,credit,debit_base,credit_base
       from public.journal_entry_lines where journal_entry_id=posted_journal
       except all
       select gl_account_id,currency_id,credit,debit,credit_base,debit_base
       from public.journal_entry_lines where journal_entry_id=reversal_journal
     ) then
    raise exception 'Open-shift expense reversal did not restore expected cash and mirror the journal';
  end if;
  result:=pg_temp.drawer_expense(v_branch,category_id,cash_id,base_currency);
  if not exists(select 1 from public.financial_transactions f where f.source_expense_id=(result->>'expense_id')::bigint
    and f.pos_session_id is null) then
    raise exception 'An operator without a shift was assigned to someone else''s drawer';
  end if;

  perform pg_temp.drawer_jwt(cashier);
  begin
    perform public.pos_close_shift(session_id,review,attempt);
    raise exception 'Close accepted stale evidence after offsetting movements';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics details=pg_exception_detail;
    if details is distinct from 'POS_RECOUNT_REQUIRED' then raise; end if;
  end;

  insert into public.parties(party_type,name) values('PERSON','POS rollback voucher party') returning id into v_party;
  insert into public.customers(party_id) values(v_party);
  insert into public.suppliers(party_id) values(v_party);
  foreach type in array array['CUSTOMER_RECEIPT','SUPPLIER_PAYMENT'] loop
    pay_id:=pg_temp.drawer_advance_voucher(v_branch,v_party,type,base_currency,cash_id,bank_id);
    cash_amount:=case type when 'CUSTOMER_RECEIPT' then 110 else 90 end;
    if erp.pos_expected_for_account(session_id,cash_id) is distinct from cash_amount
       or not exists(select 1 from public.financial_transactions f where f.reference_type='PAYMENT'
         and f.reference_id=pay_id and f.financial_account_id=bank_id and f.pos_session_id is null) then
      raise exception 'Wrong cash or bank attribution for %',type;
    end if;
    perform public.reverse_payment(pay_id,'Rollback-only voucher reversal');
    if erp.pos_expected_for_account(session_id,cash_id) is distinct from 100 then
      raise exception 'Voucher reversal failed to restore drawer cash for %',type;
    end if;
  end loop;

  insert into public.parties(party_type,name) values('PERSON','POS rollback payroll party') returning id into v_party;
  insert into public.employees(party_id,branch_id) values(v_party,v_branch) returning id into v_employee;
  perform public.save_employee_salary(v_branch,v_employee,base_currency,30,1);
  accrual_id:=public.post_salary_accrual(v_branch,v_employee,erp.local_date());
  payroll_id:=public.post_payroll_movement(v_branch,v_employee,'PAY',erp.local_date(),10,
    gen_random_uuid(),accrual_id,cash_id);
  advance_id:=public.post_payroll_movement(v_branch,v_employee,'ADVANCE',erp.local_date(),5,
    gen_random_uuid(),null,cash_id);
  if erp.pos_expected_for_account(session_id,cash_id) is distinct from 85 then
    raise exception 'Salary payment and advance did not debit the drawer';
  end if;
  for pay_id in
    select p.payment_id from erp.payroll_movements p where p.id in (drawer_test.payroll_id,drawer_test.advance_id)
  loop
    perform public.reverse_payment(pay_id,'Rollback-only payroll reversal');
  end loop;
  if erp.pos_expected_for_account(session_id,cash_id) is distinct from 100 then
    raise exception 'Payroll reversals did not restore drawer cash';
  end if;

  insert into public.money_transfers(from_account_id,to_account_id,from_amount,to_amount,transfer_date,status)
  values(cash_id,bank_id,10,10,now(),'DRAFT') returning id into transfer_id;
  perform public.post_money_transfer(transfer_id);
  if erp.pos_expected_for_account(session_id,cash_id) is distinct from 90
     or not exists(select 1 from public.financial_transactions f where f.source_money_transfer_id=transfer_id
       and f.financial_account_id=bank_id and f.direction='IN' and f.pos_session_id is null) then
    raise exception 'Drawer-to-bank transfer linked the wrong side';
  end if;
  perform public.reverse_money_transfer(transfer_id,'Rollback-only transfer reversal');
  if erp.pos_expected_for_account(session_id,cash_id) is distinct from 100 then
    raise exception 'Transfer reversal did not restore drawer cash';
  end if;

  result:=pg_temp.drawer_expense(v_branch,category_id,cash_id,base_currency);
  expense_id:=(result->>'expense_id')::bigint;
  select jsonb_agg(jsonb_build_object('currency_id',a.currency_id,
    'counted_amount',case when a.account_id=cash_id then '90' else '100' end))
  into v_counts from erp.pos_cash_accounts_to_count(session_id,terminal_id) a;
  review:=public.pos_expected_cash(session_id,v_counts,recount_attempt,'Cash movement after first count');
  if public.pos_expected_cash(session_id,v_counts,recount_attempt,'Cash movement after first count')
       is distinct from review then
    raise exception 'Count retry changed its evidence';
  end if;
  result:=public.pos_close_shift(session_id,review,recount_attempt);
  if result->>'status' is distinct from 'CLOSED' then
    raise exception 'Fresh recount did not close the shift';
  end if;
  perform pg_temp.drawer_jwt(coworker);
  result:=public.reverse_expense(expense_id,'Rollback-only closed shift reversal');
  if not exists(select 1 from public.financial_transactions f where f.source_expense_id=(result->>'reversal_expense_id')::bigint
    and f.pos_session_id is null)
     or erp.pos_expected_for_account(session_id,cash_id) is distinct from 90
     or erp.pos_expected_for_account(coworker_session,cash_id) is distinct from 100 then
    raise exception 'Closed-shift inverse was assigned to a shift';
  end if;
end
$test$;

rollback;

select 'Drawer regression passed; fixtures rolled back' as result;
