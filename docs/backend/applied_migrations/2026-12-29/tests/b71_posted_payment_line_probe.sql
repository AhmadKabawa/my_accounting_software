-- Exercise the deployed B-71 guard in a rollback-only transaction.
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

do $posted_payment$
declare
  bank_id bigint;
  v_branch bigint;
  base_currency bigint:=erp.base_currency_id();
  owner_party bigint;
  finance_role bigint;
  staff uuid;
  reason_id bigint;
  pay_id bigint;
  line_id bigint;
  tag text:='b71payment_'||left(replace(gen_random_uuid()::text,'-',''),15);
begin
  select t.branch_id,a.account_id into strict v_branch,bank_id
  from public.pos_terminals t cross join lateral erp.pos_tender_accounts(t.id) a
  where t.is_active and a.account_type='BANK' and a.currency_id=base_currency
  order by t.id limit 1;
  select r.id into strict reason_id
  from public.payment_reasons r
  where r.is_active and r.applies_to='PAYMENT' and r.gl_account_id is not null
    and r.payment_type='OWNER_CONTRIBUTION' order by r.id limit 1;

  insert into public.roles(code,name) values(tag,tag) returning id into finance_role;
  insert into public.role_permissions(role_id,permission_id)
    select finance_role,id from public.permissions where code in ('finance.payments','owner.transactions');
  staff:=pg_temp.drawer_actor(finance_role,v_branch,null);
  insert into public.parties(party_type,name) values('PERSON',tag) returning id into owner_party;
  insert into public.owners(party_id,is_active) values(owner_party,true);
  insert into public.payments(branch_id,party_id,payment_type,reason_id,payment_date,status)
    values(v_branch,owner_party,'OWNER_CONTRIBUTION',reason_id,now(),'DRAFT') returning id into pay_id;
  insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,direction,line_type,payment_method)
    values(pay_id,bank_id,base_currency,4,'IN','PAYMENT','BANK_TRANSFER') returning id into line_id;

  perform pg_temp.drawer_jwt(staff);
  set local role authenticated;
  update public.payment_lines set notes='B71 draft edit' where id=line_id;
  if not found then raise exception 'Scoped finance actor could not edit an allowed draft line'; end if;
  perform public.post_payment(pay_id);
  begin
    update public.payment_lines set notes='B71 rejected edit' where id=line_id;
    raise exception 'Posted payment line edit was not rejected by the live guard';
  exception when sqlstate 'ERP03' then null;
  end;
  reset role;
  if (select status from public.payments where id=pay_id) is distinct from 'POSTED'
    or (select notes from public.payment_lines where id=line_id) is distinct from 'B71 draft edit' then
    raise exception 'Posted payment state or original line was changed';
  end if;
end $posted_payment$;
select 'B71_POSTED_PAYMENT_LINE_GUARD_PASS' as outcome;
rollback;
