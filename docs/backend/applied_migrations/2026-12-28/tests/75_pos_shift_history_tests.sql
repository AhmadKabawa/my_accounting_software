-- On an approved disposable database only. Supply pos.test75.terminal,
-- pos.test75.other_terminal, pos.test75.cashier_role and pos.test75.manager_role.
-- The synthetic terminals must belong to distinct branches with eligible cash accounts.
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

create function pg_temp.history_open(p_terminal bigint) returns bigint
language sql as $$
  select (public.pos_open_shift(gen_random_uuid(),p_terminal,
    (select jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'amount','100'))
      from erp.pos_tender_accounts(p_terminal) a where a.account_type='CASH'))->>'session_id')::bigint
$$;

do $test$
declare
  terminal bigint:=current_setting('pos.test75.terminal')::bigint;
  other_terminal bigint:=current_setting('pos.test75.other_terminal')::bigint;
  cashier_role bigint:=current_setting('pos.test75.cashier_role')::bigint;
  manager_role bigint:=current_setting('pos.test75.manager_role')::bigint;
  branch bigint;
  other_branch bigint;
  own_user uuid;
  same_branch_user uuid;
  other_branch_user uuid;
  manager uuid;
  own_shift bigint;
  same_branch_shift bigint;
  outside_shift bigint;
  page jsonb;
  attempt uuid:=gen_random_uuid();
  counts jsonb;
  local_day date:=erp.local_date();
begin
  select t.branch_id into strict branch from public.pos_terminals t where t.id=terminal;
  select t.branch_id into strict other_branch from public.pos_terminals t where t.id=other_terminal;
  if branch=other_branch then raise exception 'Expected two synthetic branches'; end if;

  own_user:=pg_temp.drawer_actor(cashier_role,branch,terminal);
  same_branch_user:=pg_temp.drawer_actor(cashier_role,branch,terminal);
  other_branch_user:=pg_temp.drawer_actor(cashier_role,other_branch,other_terminal);
  manager:=pg_temp.drawer_actor(manager_role,branch,null);

  perform pg_temp.drawer_jwt(other_branch_user);
  outside_shift:=pg_temp.history_open(other_terminal);
  perform pg_temp.drawer_jwt(same_branch_user);
  same_branch_shift:=pg_temp.history_open(terminal);
  perform pg_temp.drawer_jwt(own_user);
  own_shift:=pg_temp.history_open(terminal);
  if has_function_privilege('authenticated','erp.pos_history_rows()','EXECUTE') then
    raise exception 'Internal shift projection exposed';
  end if;
  set local role authenticated;
  page:=public.pos_shift_history(jsonb_build_object('cashier_id',own_user,'terminal_id',terminal,
    'from',local_day,'through',local_day,'status','OPEN','limit',1,'offset',0));
  if page->>'total_count' is distinct from '1'
     or page#>>'{rows,0,pos_session_id}' is distinct from own_shift::text
     or page#>>'{rows,0,can_view_balances}' is distinct from 'false'
     or (page#>'{rows,0}') ? 'expected' then
    raise exception 'History filters must scope the open cashier before paging';
  end if;
  if public.pos_shift_history_entry(same_branch_shift)<>'{}'::jsonb then
    raise exception 'Cashier read another cashier history';
  end if;
  begin
    perform public.pos_closed_shift_detail(own_shift);
    raise exception 'Closed projection exposed an open shift';
  exception when sqlstate 'ERP22' then null;
  end;
  reset role;

  perform pg_temp.drawer_jwt(manager);
  set local role authenticated;
  page:=public.pos_shift_history(jsonb_build_object('status','OPEN','limit',1,'offset',1));
  if page->>'total_count' is distinct from '2'
     or jsonb_array_length(page->'rows')<>1
     or public.pos_shift_history_entry(outside_shift)<>'{}'::jsonb
     or public.pos_shift_history_entry(own_shift)->>'can_view_balances' is distinct from 'true' then
    raise exception 'Manager or paging scope incorrect';
  end if;
  reset role;

  perform pg_temp.drawer_jwt(own_user);
  select jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'counted_amount','100'))
    into counts from erp.pos_cash_accounts_to_count(own_shift,terminal) a;
  counts:=public.pos_expected_cash(own_shift,counts,attempt);
  perform public.pos_close_shift(own_shift,counts,attempt);
  set local role authenticated;
  page:=public.pos_closed_shift_detail(own_shift);
  if page#>>'{session,status}' is distinct from 'CLOSED'
     or jsonb_typeof(page#>'{opening,0,amount}') is distinct from 'string'
     or jsonb_typeof(page#>'{reconciliations,0,difference}') is distinct from 'string'
     or page#>>'{session,can_view_balances}' is distinct from 'false' then
    raise exception 'Closed detail must return stored native money and reconciliation';
  end if;
  reset role;
end $test$;
rollback;
