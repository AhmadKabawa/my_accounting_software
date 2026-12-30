-- Reproduce O-B5 on the approved test database; all fixtures roll back.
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

do $cash_owner$
declare
  v_branch bigint;
  terminal_id bigint;
  cash_id bigint;
  base_currency bigint:=erp.base_currency_id();
  owner_party bigint;
  permitted_role bigint;
  actor uuid;
  coworker uuid;
  shift_id bigint;
  coworker_shift bigint;
  opening jsonb;
  reason_id bigint;
  pay_id bigint;
  reversal_id bigint;
  result jsonb;
  tag text:='ownercash_'||left(replace(gen_random_uuid()::text,'-',''),15);
begin
  select t.id,t.branch_id,a.account_id into strict terminal_id,v_branch,cash_id
    from public.pos_terminals t cross join lateral erp.pos_tender_accounts(t.id) a
    where t.is_active and a.account_type='CASH' and a.currency_id=base_currency
    order by t.id limit 1;
  select jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'amount','100') order by a.currency_id)
    into opening from erp.pos_tender_accounts(terminal_id) a where a.account_type='CASH';
  select r.id into strict reason_id from public.payment_reasons r
    where r.is_active and r.payment_type='OWNER_CONTRIBUTION' and r.gl_account_id is not null
    order by r.id limit 1;
  insert into public.roles(code,name) values(tag,tag) returning id into permitted_role;
  insert into public.role_permissions(role_id,permission_id)
    select permitted_role,id from public.permissions
    where code in ('finance.payments','owner.transactions','pos.session','reconcile.cash','payment.cancel');
  actor:=pg_temp.drawer_actor(permitted_role,v_branch,terminal_id);
  coworker:=pg_temp.drawer_actor(permitted_role,v_branch,terminal_id);
  perform pg_temp.drawer_jwt(coworker);
  set local role authenticated;
  coworker_shift:=(public.pos_open_shift(gen_random_uuid(),terminal_id,opening)->>'session_id')::bigint;
  reset role;
  perform pg_temp.drawer_jwt(actor);
  set local role authenticated;
  shift_id:=(public.pos_open_shift(gen_random_uuid(),terminal_id,opening)->>'session_id')::bigint;
  reset role;

  insert into public.parties(party_type,name) values('PERSON',tag) returning id into owner_party;
  insert into public.owners(party_id,is_active) values(owner_party,true);
  insert into public.payments(branch_id,party_id,payment_type,reason_id,payment_date,status)
    values(v_branch,owner_party,'OWNER_CONTRIBUTION',reason_id,now(),'DRAFT') returning id into pay_id;
  insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,direction,line_type,payment_method)
    values(pay_id,cash_id,base_currency,4,'IN','PAYMENT','CASH');
  set local role authenticated;
  perform public.post_payment(pay_id);
  reset role;
  if not exists (select 1 from public.financial_transactions t where t.reference_type='PAYMENT'
    and t.reference_id=pay_id and t.financial_account_id=cash_id and t.pos_session_id is null and t.amount=4)
    or erp.pos_expected_for_account(shift_id,cash_id) is distinct from 100
    or erp.pos_expected_for_account(coworker_shift,cash_id) is distinct from 100 then
    raise exception 'Expected deployed owner cash contribution to post without modifying either drawer';
  end if;

  set local role authenticated;
  result:=public.reverse_payment(pay_id,'Rollback-only O-B5 fixture');
  reset role;
  reversal_id:=(result->>'reversal_payment_id')::bigint;
  if not exists (select 1 from public.financial_transactions t where t.reference_type='PAYMENT'
    and t.reference_id=reversal_id and t.financial_account_id=cash_id and t.pos_session_id is null
    and t.amount=4 and t.direction='OUT')
    or erp.pos_expected_for_account(shift_id,cash_id) is distinct from 100
    or erp.pos_expected_for_account(coworker_shift,cash_id) is distinct from 100 then
    raise exception 'Expected reversal of unlinked owner cash to leave drawer attribution unchanged';
  end if;
end $cash_owner$;
select 'OWNER_CASH_UNLINKED_FROM_OPEN_DRAWERS_REPRODUCED' as outcome;
rollback;
