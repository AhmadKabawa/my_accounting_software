-- Rollback-only rehearsal and acceptance against the approved test project.
-- Synthetic cashbox, terminal, users, and two native cash accounts. No durable fixtures.
begin;
set local lock_timeout = '4s';
set local statement_timeout = '45s';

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


do $test$
<<t74>>
declare
  source_terminal public.pos_terminals;
  terminal_id bigint;
  branch_id bigint;
  box_id bigint;
  wrong_box bigint;
  ca_id bigint;
  wrong_account bigint;
  category_id bigint;
  category_gl bigint;
  cash_gl bigint;
  cashier_role bigint;
  reviewer_role bigint;
  actor uuid;
  coworker uuid;
  reviewer uuid;
  own_shift bigint;
  coworker_shift bigint;
  expense bigint;
  late_expense bigint;
  foreign_expense bigint;
  wrong_expense bigint;
  cash_account bigint;
  cash_currency bigint:=erp.base_currency_id();
  opening jsonb;
  counts jsonb;
  context jsonb;
  page jsonb;
  first_result jsonb;
  journal_id bigint;
  attempt uuid:=gen_random_uuid();
  tag text:='T74_'||left(replace(gen_random_uuid()::text,'-',''),12);
  acc record;
begin
  perform erp.assert_period_open(erp.local_date());
  select t.* into strict source_terminal from public.pos_terminals t
  where t.is_active and exists(select 1 from erp.pos_tender_accounts(t.id) a
    where a.account_type='CASH' and a.currency_id=cash_currency)
  order by t.id limit 1;
  branch_id:=source_terminal.branch_id;
  select r.id into strict cashier_role from public.roles r where r.code='CASHIER' and r.is_active;
  select r.id into strict reviewer_role from public.roles r where r.code='ACCOUNTANT' and r.is_active;
  select k.id,k.gl_account_id into strict category_id,category_gl
  from public.expense_categories k where k.is_active and k.gl_account_id is not null order by k.id limit 1;

  insert into public.cashboxes(branch_id,name,code) values(branch_id,tag,tag) returning id into box_id;
  insert into public.cashboxes(branch_id,name,code) values(branch_id,tag||'W',tag||'W') returning id into wrong_box;
  for acc in select a.currency_id,f.gl_account_id from erp.pos_tender_accounts(source_terminal.id) a
    join public.financial_accounts f on f.id=a.account_id where a.account_type='CASH'
  loop
    insert into public.cashbox_accounts(cashbox_id,currency_id)
    values(box_id,acc.currency_id) returning id into ca_id;
    insert into public.financial_accounts(name,type,currency_id,branch_id,cashbox_account_id,gl_account_id)
    values(tag,'CASH',acc.currency_id,branch_id,ca_id,acc.gl_account_id);
    if acc.currency_id=cash_currency then
      cash_gl:=acc.gl_account_id;
      insert into public.cashbox_accounts(cashbox_id,currency_id)
      values(wrong_box,cash_currency) returning id into ca_id;
      insert into public.financial_accounts(name,type,currency_id,branch_id,cashbox_account_id,gl_account_id)
      values(tag||'W','CASH',cash_currency,branch_id,ca_id,cash_gl) returning id into wrong_account;
    end if;
  end loop;
  insert into public.pos_terminals(branch_id,name,code,cashbox_id,default_warehouse_id)
  values(branch_id,tag,tag,box_id,source_terminal.default_warehouse_id) returning id into terminal_id;
  select jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'amount','100') order by a.currency_id)
  into opening from erp.pos_tender_accounts(terminal_id) a where a.account_type='CASH';
  if jsonb_array_length(opening)<2 then raise exception 'Fixture requires two cash currencies'; end if;

  actor:=pg_temp.drawer_actor(cashier_role,branch_id,terminal_id);
  coworker:=pg_temp.drawer_actor(cashier_role,branch_id,terminal_id);
  reviewer:=pg_temp.drawer_actor(reviewer_role,branch_id,null);
  perform pg_temp.drawer_jwt(coworker);
  set local role authenticated;
  coworker_shift:=(public.pos_open_shift(gen_random_uuid(),terminal_id,opening)->>'session_id')::bigint;
  reset role;
  perform pg_temp.drawer_jwt(actor);
  set local role authenticated;
  own_shift:=(public.pos_open_shift(gen_random_uuid(),terminal_id,opening)->>'session_id')::bigint;
  context:=public.pos_expense_context(own_shift);
  if context->>'status' is distinct from 'READY' or context ? 'expected' or context ? 'balance'
     or (context->>'currency_id')::bigint is distinct from cash_currency then
    raise exception 'Expected base currency and non-disclosing context';
  end if;
  cash_account:=(context->>'account_id')::bigint;

  -- Mirrors authenticated PostgREST table create (including returned ID).
  insert into public.expenses(branch_id,expense_category_id,amount,currency_id,
    exchange_rate,financial_account_id,expense_date,status,reference_number)
  values(branch_id,category_id,10,cash_currency,1,cash_account,now(),'DRAFT',tag)
  returning id into expense;
  insert into public.expenses(branch_id,expense_category_id,amount,currency_id,
    exchange_rate,financial_account_id,expense_date,status)
  values(branch_id,category_id,1,cash_currency,1,cash_account,now(),'DRAFT') returning id into late_expense;
  insert into public.expenses(branch_id,expense_category_id,amount,currency_id,
    exchange_rate,financial_account_id,expense_date,status)
  values(branch_id,category_id,1,cash_currency,1,wrong_account,now(),'DRAFT') returning id into wrong_expense;
  reset role;
  perform pg_temp.drawer_jwt(coworker);
  set local role authenticated;
  insert into public.expenses(branch_id,expense_category_id,amount,currency_id,
    exchange_rate,financial_account_id,expense_date,status)
  values(branch_id,category_id,1,cash_currency,1,cash_account,now(),'DRAFT') returning id into foreign_expense;
  reset role;
  perform pg_temp.drawer_jwt(actor);
  set local role authenticated;
  begin
    perform public.pos_post_expense(own_shift,foreign_expense);
    raise exception 'Shift owner could post another cashier expense';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform public.pos_post_expense(own_shift,wrong_expense);
    raise exception 'Wrong drawer account accepted';
  exception when sqlstate 'ERP22' then null;
  end;
  first_result:=public.pos_post_expense(own_shift,expense);
  journal_id:=(first_result->>'journal_id')::bigint;
  if first_result->>'status' is distinct from 'POSTED'
     or first_result ? 'expected' or first_result ? 'balance'
     or public.pos_post_expense(own_shift,expense)->>'session_id' is distinct from own_shift::text then
    raise exception 'Post/retry returned incorrect result or drawer balance';
  end if;
  page:=public.pos_my_shift_expenses(own_shift,tag,'reference_asc',1,0);
  if page->>'total_count' is distinct from '1' or page->>'unreviewed_count' is distinct from '1'
     or jsonb_typeof(page#>'{rows,0,amount}') is distinct from 'string'
     or (page#>>'{rows,0,amount}')::numeric is distinct from 10
     or page ? 'expected' or page ? 'balance' then
    raise exception 'Scoped list must include exact document and no drawer balances';
  end if;
  page:=public.pos_my_shift_expenses(own_shift,tag,'reference_asc',1,1);
  if page->>'total_count' is distinct from '1' or page->'rows' is distinct from '[]'::jsonb then
    raise exception 'Search count must precede pagination';
  end if;
  begin
    perform public.pos_my_shift_expenses(own_shift,'','invalid',25,0);
    raise exception 'Invalid sort accepted';
  exception when sqlstate 'ERP22' then null;
  end;
  begin
    perform public.list_expenses_for_review(branch_id);
    raise exception 'Cashier can see privileged expense review';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;

  if exists(select 1 from public.financial_transactions f where f.source_expense_id in (foreign_expense,wrong_expense))
     or exists(select 1 from public.expenses e where e.id in (foreign_expense,wrong_expense) and e.status<>'DRAFT') then
    raise exception 'Rejected draft yielded posting effect';
  end if;
  if (select count(*) from public.financial_transactions f where f.source_expense_id=expense
       and f.pos_session_id=own_shift and f.direction='OUT' and f.amount=10)<>1
     or erp.pos_expected_for_account(own_shift,cash_account) is distinct from 90
     or erp.pos_expected_for_account(coworker_shift,cash_account) is distinct from 100 then
    raise exception 'Expense cash movements must debit only the correct shift';
  end if;
  if (select count(*) from public.journal_entry_lines l where l.journal_entry_id=t74.journal_id)<>2
     or not exists(select 1 from public.journal_entry_lines l where l.journal_entry_id=t74.journal_id
       and l.gl_account_id=category_gl and l.currency_id=cash_currency and l.debit=10 and l.debit_base=10)
     or not exists(select 1 from public.journal_entry_lines l where l.journal_entry_id=t74.journal_id
       and l.gl_account_id=cash_gl and l.currency_id=cash_currency and l.credit=10 and l.credit_base=10) then
    raise exception 'Accounting journal is not balanced as expected';
  end if;

  perform pg_temp.drawer_jwt(reviewer);
  set local role authenticated;
  if not exists(select 1 from public.list_expenses_for_review(branch_id) r
    where r.expense_id=expense and r.pos_session_id=own_shift and r.review_status='PENDING') then
    raise exception 'Accountant cannot review linked expense';
  end if;
  begin
    perform public.pos_expense_context(own_shift);
    raise exception 'Non-POS role could read cashier posting context';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;
  perform pg_temp.drawer_jwt(coworker);
  set local role authenticated;
  begin
    perform public.pos_expense_context(own_shift);
    raise exception 'Another cashier could read posting context';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform public.pos_my_shift_expenses(own_shift);
    raise exception 'Another cashier could read expense history';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform public.pos_post_expense(own_shift,late_expense);
    raise exception 'Another cashier could post against shift';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;

  perform pg_temp.drawer_jwt(actor);
  select jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'counted_amount',
    erp.pos_expected_for_account(own_shift,a.account_id)::text))
  into counts from erp.pos_cash_accounts_to_count(own_shift,terminal_id) a;
  set local role authenticated;
  counts:=public.pos_expected_cash(own_shift,counts,attempt);
  perform public.pos_close_shift(own_shift,counts,attempt);
  context:=public.pos_expense_context(own_shift);
  if context is distinct from jsonb_build_object('status','SHIFT_CHANGED') then
    raise exception 'Closed shift should disclose no account info';
  end if;
  begin
    perform public.pos_post_expense(own_shift,late_expense);
    raise exception 'Closed shift accepted new expense';
  exception when sqlstate 'ERP22' then null;
  end;
  if public.pos_post_expense(own_shift,expense)->>'status' is distinct from 'POSTED' then
    raise exception 'Retry after close did not recognize prior posting';
  end if;
  reset role;
  if exists(select 1 from public.financial_transactions f where f.source_expense_id=late_expense)
     or (select e.status from public.expenses e where e.id=late_expense) is distinct from 'DRAFT' then
    raise exception 'Closed shift rejection left posting effect';
  end if;
end $test$;

rollback;
select '74 cashier regression passed; synthetic fixtures rolled back' result;
