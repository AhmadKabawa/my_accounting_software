-- Session A on the authorized test database. Run B concurrently on another connection.
begin;
set local statement_timeout='34s';
select 1 from public.fiscal_periods where id=erp.period_for(erp.local_date()) and status='OPEN' for no key update;
select pg_backend_pid() as pid,statement_timestamp() as began_holding,pg_sleep(22),clock_timestamp() as finished_holding;
rollback;

-- Session B on the authorized test database, while A holds the lock.
begin;
set local lock_timeout='900ms';
set local statement_timeout='35s';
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

do $period_wait$
declare
  v_branch bigint;
  bank_id bigint;
  ccy bigint:=erp.base_currency_id();
  role_id bigint;
  actor uuid;
  party bigint;
  voucher bigint;
  reason_id bigint;
  stack text;
  tag text:='periodwait_'||left(replace(gen_random_uuid()::text,'-',''),14);
begin
  select t.branch_id,a.account_id into strict v_branch,bank_id
  from public.pos_terminals t cross join lateral erp.pos_tender_accounts(t.id) a
  where t.is_active and a.account_type='BANK' and a.currency_id=ccy order by t.id limit 1;

  insert into public.roles(code,name) values(tag,tag) returning id into role_id;
  insert into public.role_permissions(role_id,permission_id)
    select role_id,id from public.permissions where code in ('finance.payments','owner.transactions');
  actor:=pg_temp.drawer_actor(role_id,v_branch,null);
  insert into public.parties(party_type,name) values('PERSON',tag) returning id into party;
  insert into public.owners(party_id,is_active) values(party,true);
  select r.id into strict reason_id from public.payment_reasons r
    where r.is_active and r.payment_type='OWNER_CONTRIBUTION' and r.gl_account_id is not null order by r.id limit 1;
  insert into public.payments(branch_id,party_id,payment_type,reason_id,payment_date,status)
    values(v_branch,party,'OWNER_CONTRIBUTION',reason_id,now(),'DRAFT') returning id into voucher;
  insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,direction,line_type,payment_method)
    values(voucher,bank_id,ccy,4,'IN','PAYMENT','BANK_TRANSFER');

  perform pg_temp.drawer_jwt(actor);
  set local role authenticated;
  begin
    perform public.post_payment(voucher);
    raise exception 'Payment must wait for the independent fiscal period row lock';
  exception when lock_not_available then
    get stacked diagnostics stack=pg_exception_context;
    if stack not like '%journal_guard%' or stack not like '%fiscal_periods%' then raise; end if;
  end;
  reset role;
  if (select status from public.payments where id=voucher) is distinct from 'DRAFT'
     or exists(select 1 from public.financial_transactions t where t.reference_type='PAYMENT' and t.reference_id=voucher)
     or exists(select 1 from public.journal_entries j where j.source_type='PAYMENT' and j.source_id=voucher) then
    raise exception 'Contended journal insert wrote payment state or ledger rows';
  end if;
end $period_wait$;
select 'ACC02_PAYMENT_WAITED_ON_PERIOD_ROW' as outcome,pg_backend_pid() as pid,
  transaction_timestamp() as began,clock_timestamp() as finished;
rollback;
