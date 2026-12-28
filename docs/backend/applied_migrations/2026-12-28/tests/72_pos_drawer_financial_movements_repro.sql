begin;
set local lock_timeout = '4s';
set local statement_timeout = '25s';

do $test$
declare
  actor uuid := gen_random_uuid();
  tag text := 'pos-drawer-' || actor::text;
  role_id bigint;
  party_id bigint;
  employee_id bigint;
  terminal_id bigint;
  branch_id bigint;
  cash_id bigint;
  base_currency bigint := erp.base_currency_id();
  category_id bigint;
  opening jsonb;
  session_id bigint;
  expense_id bigint;
  movement public.financial_transactions;
  before_amount numeric;
  after_amount numeric;
begin
  perform erp.assert_period_open(erp.local_date());
  select t.id, t.branch_id, a.account_id into strict terminal_id, branch_id, cash_id
  from public.pos_terminals t
  cross join lateral erp.pos_tender_accounts(t.id) a
  where t.is_active and a.account_type='CASH' and a.currency_id=base_currency
  order by t.id limit 1;

  select id into strict category_id from public.expense_categories
  where is_active and gl_account_id is not null order by id limit 1;
  select jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'amount','100') order by a.currency_id)
  into opening from erp.pos_tender_accounts(terminal_id) a where a.account_type='CASH';

  insert into public.roles(code,name) values('TD_' || left(replace(actor::text,'-',''),16),tag)
  returning id into role_id;
  insert into public.role_permissions(role_id,permission_id)
  select role_id,p.id from public.permissions p where p.code in ('pos.session','finance.expenses');
  insert into auth.users(id,email,aud,role)
  values(actor,tag||'@example.invalid','authenticated','authenticated');
  insert into public.parties(party_type,name) values('PERSON',tag) returning id into party_id;
  insert into public.employees(party_id) values(party_id) returning id into employee_id;
  insert into public.users(id,employee_id,username,email)
  values(actor,employee_id,'td_'||replace(actor::text,'-',''),tag||'@example.invalid');
  insert into public.user_roles(user_id,role_id) values(actor,role_id);
  insert into public.user_branch_access(user_id,branch_id,can_view,can_operate)
  values(actor,branch_id,true,true);
  insert into public.user_pos_terminals(user_id,pos_terminal_id,is_default)
  values(actor,terminal_id,true);
  perform set_config('request.jwt.claim.sub',actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);

  session_id := (public.pos_open_shift(gen_random_uuid(),terminal_id,opening)->>'session_id')::bigint;
  before_amount := erp.pos_expected_for_account(session_id,cash_id);
  insert into public.expenses(branch_id,expense_category_id,amount,currency_id,
    exchange_rate,financial_account_id,expense_date,notes,status)
  values(branch_id,category_id,10,base_currency,1,cash_id,now(),tag,'DRAFT')
  returning id into expense_id;
  perform public.post_expense(expense_id);
  select * into strict movement from public.financial_transactions f where f.source_expense_id=expense_id;
  after_amount := erp.pos_expected_for_account(session_id,cash_id);

  if before_amount is distinct from 100 or movement.amount is distinct from 10
     or movement.direction is distinct from 'OUT' then
    raise exception 'Unexpected baseline fixture: before=%, amount=%, direction=%',
      before_amount,movement.amount,movement.direction;
  end if;
  if after_amount is distinct from 100 or movement.pos_session_id is not null then
    raise exception 'Missing-link defect not reproduced; expected=%, attached=%',
      after_amount,movement.pos_session_id is not null;
  end if;
end
$test$;

rollback;

select 'Reproduced: opening 100, posted cash OUT 10 with no shift, expected still 100; rolled back' as result;
