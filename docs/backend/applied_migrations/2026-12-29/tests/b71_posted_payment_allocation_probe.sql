-- Approved test project only. Payment allocation write assertions roll back.
begin;
set local lock_timeout='4s';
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

do $allocation_guard$
declare
  v_branch bigint;
  bank_id bigint;
  base_ccy bigint:=erp.base_currency_id();
  customer_party bigint;
  role_id bigint;
  actor uuid;
  payment_id bigint;
  payment_line bigint;
  allocation_id bigint;
  tag text:='allocb71_'||left(replace(gen_random_uuid()::text,'-',''),14);
begin
  select t.branch_id,a.account_id into strict v_branch,bank_id
    from public.pos_terminals t cross join lateral erp.pos_tender_accounts(t.id) a
    where t.is_active and a.account_type='BANK' and a.currency_id=base_ccy order by t.id limit 1;
  select c.party_id into strict customer_party from public.customers c where c.is_active order by c.id limit 1;
  insert into public.roles(code,name) values(tag,tag) returning id into role_id;
  insert into public.role_permissions(role_id,permission_id)
    select role_id,p.id from public.permissions p where p.code in ('finance.payments','parties.view');
  actor:=pg_temp.drawer_actor(role_id,v_branch,null);
  perform pg_temp.drawer_jwt(actor);
  set local role authenticated;

  insert into public.payments(branch_id,party_id,payment_type,payment_context,payment_date,status)
    values(v_branch,customer_party,'CUSTOMER_RECEIPT','ADVANCE_PAYMENT',now(),'DRAFT') returning id into payment_id;
  insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,direction,line_type,payment_method)
    values(payment_id,bank_id,base_ccy,4,'IN','PAYMENT','BANK_TRANSFER') returning id into payment_line;
  insert into public.payment_allocations(payment_id,payment_line_id,party_id,debt_currency_id,source_currency_id,
      settled_amount,source_amount,exchange_rate,allocation_type)
    values(payment_id,payment_line,customer_party,base_ccy,base_ccy,4,4,1,'ADVANCE') returning id into allocation_id;
  update public.payment_allocations set notes='Draft allocation' where id=allocation_id;
  if not found then raise exception 'Allowed draft allocation matched no rows'; end if;
  perform public.post_payment(payment_id);
  begin
    update public.payment_allocations set notes='Rejected update' where id=allocation_id;
    raise exception 'Posted allocation did not reject an ordinary edit';
  exception when sqlstate 'ERP03' then null;
  end;
  reset role;
  if (select status from public.payments where id=payment_id) is distinct from 'POSTED'
     or (select notes from public.payment_allocations where id=allocation_id) is distinct from 'Draft allocation' then
    raise exception 'Posted receipt state or allocation notes changed';
  end if;
end $allocation_guard$;
select 'B71_POSTED_PAYMENT_ALLOCATION_PASS' as outcome;
rollback;
