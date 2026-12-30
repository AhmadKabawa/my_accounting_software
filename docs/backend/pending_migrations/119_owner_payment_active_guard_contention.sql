-- Run the halves in independent connections on the authorized test project.
-- Session A: take the same row lock as an ordinary non-key state update, without editing data.
begin;
set local statement_timeout='34s';
select 1 from public.owners o where o.is_active order by o.party_id limit 1 for no key update;
select pg_backend_pid() as pid,statement_timestamp() as began_holding,pg_sleep(22),clock_timestamp() as finished_holding;
rollback;

-- Session B: start while A holds its lock. Begin a transaction and run the
-- candidate, omitting only its outer transaction statements, then run the probe.
set local lock_timeout='900ms';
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

do $owner_payment_contention$
declare
  party bigint;
  v_branch bigint;
  finance_role bigint;
  staff uuid;
  voucher bigint;
  tag text:='ownerwait_'||left(replace(gen_random_uuid()::text,'-',''),14);
begin
  select o.party_id into strict party from public.owners o where o.is_active order by o.party_id limit 1;
  select min(id) into strict v_branch from public.branches;
  if v_branch is null then raise exception 'Test branch required'; end if;
  insert into public.roles(code,name) values(tag,tag) returning id into finance_role;
  insert into public.role_permissions(role_id,permission_id)
    select finance_role,id from public.permissions where code in ('finance.payments','owner.transactions');
  staff:=pg_temp.drawer_actor(finance_role,v_branch,null);
  insert into public.payments(branch_id,party_id,payment_type,payment_date,status)
    values(v_branch,party,'OWNER_CONTRIBUTION',now(),'DRAFT') returning id into voucher;
  perform pg_temp.drawer_jwt(staff);
  set local role authenticated;
  begin
    perform public.post_payment(voucher);
    raise exception 'Expected owner row lock wait';
  exception when lock_not_available then null;
  end;
  reset role;
  if (select status from public.payments where id=voucher) is distinct from 'DRAFT'
     or exists(select 1 from public.financial_transactions where reference_type='PAYMENT' and reference_id=voucher) then
    raise exception 'Lock wait changed payment or ledger state';
  end if;
end $owner_payment_contention$;
select 'OWNER_POST_WAITED_FOR_OWNER_ROW' as outcome,pg_backend_pid() as pid,
  transaction_timestamp() as began, clock_timestamp() as finished;

rollback;
