-- Run on the test project only, in a transaction ending with ROLLBACK.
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

do $transfer_create$
declare
  terminal_id bigint;
  v_branch bigint;
  cash_id bigint;
  bank_id bigint;
  v_role bigint;
  actor uuid;
  base_currency bigint:=erp.base_currency_id();
  attempt uuid:=gen_random_uuid();
  transfer_id bigint;
  constraint_name text;
  visible jsonb;
  tag text:='transferkey_'||left(replace(gen_random_uuid()::text,'-',''),15);
begin
  select t.id,t.branch_id,a.account_id into strict terminal_id,v_branch,cash_id
  from public.pos_terminals t cross join lateral erp.pos_tender_accounts(t.id) a
  where t.is_active and a.account_type='CASH' and a.currency_id=base_currency order by t.id limit 1;
  select a.account_id into strict bank_id from erp.pos_tender_accounts(terminal_id) a
  where a.account_type='BANK' and a.currency_id=base_currency;
  insert into public.roles(code,name) values(tag,tag) returning id into v_role;
  insert into public.role_permissions(role_id,permission_id)
    select v_role,id from public.permissions where code='finance.manage';
  actor:=pg_temp.drawer_actor(v_role,v_branch,null);
  perform pg_temp.drawer_jwt(actor);
  set local role authenticated;

  insert into public.money_transfers(uuid,from_account_id,to_account_id,from_amount,to_amount,transfer_date,status)
  values(attempt,cash_id,bank_id,10,10,now(),'DRAFT') returning id into transfer_id;
  begin
    insert into public.money_transfers(uuid,from_account_id,to_account_id,from_amount,to_amount,transfer_date,status)
    values(attempt,cash_id,bank_id,10,10,now(),'DRAFT');
    raise exception 'Repeated transfer identity unexpectedly created another row';
  exception when unique_violation then
    get stacked diagnostics constraint_name=constraint_name;
    if constraint_name is distinct from 'ux_money_transfers_uuid' then raise; end if;
  end;
  select jsonb_build_object('id',t.id,'status',t.status,'amount',t.from_amount)
    into strict visible from public.money_transfers t where t.uuid=attempt and t.created_by=actor;
  if (visible->>'id')::bigint is distinct from transfer_id or visible->>'status' is distinct from 'DRAFT'
      or (visible->>'amount')::numeric is distinct from 10 then
    raise exception 'Retry lookup did not recover the original untouched draft';
  end if;
  reset role;
  if (select count(*) from public.money_transfers where uuid=attempt)<>1
     or exists(select 1 from public.financial_transactions where source_money_transfer_id=transfer_id) then
    raise exception 'Create replay made additional money transfer or ledger rows';
  end if;
end $transfer_create$;
select 'TRANSFER_DRAFT_UUID_REPLAY_SQL_PASS' as outcome;
rollback;
