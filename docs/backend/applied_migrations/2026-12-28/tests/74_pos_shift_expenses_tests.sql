-- Use a disposable database with a synthetic terminal and role fixture.
-- Supply pos.test74.terminal, pos.test74.role and pos.test74.category for that fixture. The role needs POS, expense posting,
-- reconciliation and S65 read permissions.
-- Never use a live data set. The file makes no durable changes.
begin;
set local lock_timeout='4s';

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
declare
  terminal_id bigint:=current_setting('pos.test74.terminal')::bigint;
  role_id bigint:=current_setting('pos.test74.role')::bigint;
  category_id bigint:=current_setting('pos.test74.category')::bigint;
  branch_id bigint;
  opening jsonb;
  actor uuid;
  coworker uuid;
  own_shift bigint;
  expense bigint;
  late_expense bigint;
  foreign_expense bigint;
  cash_account bigint;
  cash_currency bigint;
  attempt uuid:=gen_random_uuid();
  counts jsonb;
  context jsonb;
  page jsonb;
  first_result jsonb;
begin
  select t.branch_id into strict branch_id from public.pos_terminals t where t.id=terminal_id;
  select jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'amount','100'))
  into opening from erp.pos_tender_accounts(terminal_id) a where a.account_type='CASH';

  actor:=pg_temp.drawer_actor(role_id,branch_id,terminal_id);
  coworker:=pg_temp.drawer_actor(role_id,branch_id,terminal_id);
  perform pg_temp.drawer_jwt(actor);
  own_shift:=(public.pos_open_shift(gen_random_uuid(),terminal_id,opening)->>'session_id')::bigint;
  context:=public.pos_expense_context(own_shift);
  if context->>'status' is distinct from 'READY' or context ? 'expected' then
    raise exception 'Fixture must choose an unambiguous cash account without drawer totals';
  end if;
  cash_account:=(context->>'account_id')::bigint;
  cash_currency:=(context->>'currency_id')::bigint;
  if cash_currency is distinct from erp.base_currency_id() then
    raise exception 'Fixture must provide a base-currency drawer account';
  end if;

  insert into public.expenses(branch_id,expense_category_id,amount,currency_id,
    exchange_rate,financial_account_id,expense_date,status,reference_number)
  values(branch_id,category_id,10,cash_currency,1,cash_account,now(),'DRAFT','POS-TEST-74')
  returning id into expense;
  insert into public.expenses(branch_id,expense_category_id,amount,currency_id,
    exchange_rate,financial_account_id,expense_date,status)
  values(branch_id,category_id,1,cash_currency,1,cash_account,now(),'DRAFT') returning id into late_expense;

  -- A second cashier's draft in the same branch is not owned by the
  -- shift owner, even when both cashiers have identical permissions.
  perform pg_temp.drawer_jwt(coworker);
  insert into public.expenses(branch_id,expense_category_id,amount,currency_id,
    exchange_rate,financial_account_id,expense_date,status)
  values(branch_id,category_id,1,cash_currency,1,cash_account,now(),'DRAFT')
  returning id into foreign_expense;
  perform pg_temp.drawer_jwt(actor);

  set local role authenticated;
  begin
    perform public.pos_post_expense(own_shift,foreign_expense);
    raise exception 'Shift owner could post another cashier''s expense';
  exception when sqlstate 'ERP16' then null;
  end;
  first_result:=public.pos_post_expense(own_shift,expense);
  if first_result->>'status' is distinct from 'POSTED'
     or public.pos_post_expense(own_shift,expense)->>'session_id' is distinct from own_shift::text then
    raise exception 'Post and retry must agree on the durable session';
  end if;
  page:=public.pos_my_shift_expenses(own_shift,'POS-TEST-74','reference_asc',1,0);
  if page->>'total_count' is distinct from '1' or page->>'unreviewed_count' is distinct from '1'
     or page#>>'{rows,0,amount}' is null or jsonb_typeof(page#>'{rows,0,amount}')<>'string'
     or page ? 'expected' or page ? 'balance' then
    raise exception 'Scoped read must return the posted document without drawer totals';
  end if;
  page:=public.pos_my_shift_expenses(own_shift,'POS-TEST-74','reference_asc',1,1);
  if page->>'total_count' is distinct from '1' or page->'rows' is distinct from '[]'::jsonb then
    raise exception 'Counts and search must be applied before paging';
  end if;
  reset role;

  if exists(select 1 from public.financial_transactions f where f.source_expense_id=foreign_expense)
     or (select e.status from public.expenses e where e.id=foreign_expense) is distinct from 'DRAFT' then
    raise exception 'Foreign-expense rejection left a posting effect';
  end if;

  if (select count(*) from public.financial_transactions f where f.source_expense_id=expense
       and f.pos_session_id=own_shift and f.direction='OUT')<>1
     or erp.pos_expected_for_account(own_shift,cash_account) is distinct from 90 then
    raise exception 'Exactly one attributed cash movement must affect the count';
  end if;
  if not exists(select 1 from public.list_expenses_for_review(branch_id) r
    where r.expense_id=expense and r.pos_session_id=own_shift and r.review_status='PENDING') then
    raise exception 'S65 must include the linked posted expense';
  end if;

  perform pg_temp.drawer_jwt(coworker);
  set local role authenticated;
  begin
    perform public.pos_expense_context(own_shift);
    raise exception 'Another cashier could read the expense posting context';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform public.pos_my_shift_expenses(own_shift);
    raise exception 'Another cashier could read the expense list';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform public.pos_post_expense(own_shift,late_expense);
    raise exception 'Another cashier could post against the shift';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;

  perform pg_temp.drawer_jwt(actor);
  select jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'counted_amount',
    erp.pos_expected_for_account(own_shift,a.account_id)::text))
  into counts from erp.pos_cash_accounts_to_count(own_shift,terminal_id) a;
  counts:=public.pos_expected_cash(own_shift,counts,attempt);
  perform public.pos_close_shift(own_shift,counts,attempt);
  context:=public.pos_expense_context(own_shift);
  if context is distinct from jsonb_build_object('status','SHIFT_CHANGED') then
    raise exception 'Closed-shift context must fail closed without account data';
  end if;
  begin
    perform public.pos_post_expense(own_shift,late_expense);
    raise exception 'A draft must not post after the shift closes';
  exception when sqlstate 'ERP22' then null;
  end;
  if exists(select 1 from public.financial_transactions f where f.source_expense_id=late_expense)
     or (select e.status from public.expenses e where e.id=late_expense) is distinct from 'DRAFT' then
    raise exception 'Closed-shift rejection left a posting effect';
  end if;
  if public.pos_post_expense(own_shift,expense)->>'status' is distinct from 'POSTED' then
    raise exception 'Retry after close must recognize an already posted expense';
  end if;
end $test$;

rollback;
