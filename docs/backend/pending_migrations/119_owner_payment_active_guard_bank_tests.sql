-- Run inside a rollback-only test transaction with the candidate installed.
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

do $owner_bank$
declare
  bank_id bigint;
  v_branch bigint;
  base_currency bigint:=erp.base_currency_id();
  owner_party bigint;
  role_id bigint;
  actor uuid;
  payment_kind text;
  flow text;
  reason_id bigint;
  pay_id bigint;
  posted jsonb;
  reversed jsonb;
  reversal_id bigint;
  posted_journal bigint;
  reversal_journal bigint;
  tag text:='ownerbank_'||left(replace(gen_random_uuid()::text,'-',''),15);
begin
  select t.branch_id,a.account_id into strict v_branch,bank_id
  from public.pos_terminals t cross join lateral erp.pos_tender_accounts(t.id) a
  where t.is_active and a.account_type='BANK' and a.currency_id=base_currency
  order by t.id limit 1;

  insert into public.roles(code,name) values(tag,tag) returning id into role_id;
  insert into public.role_permissions(role_id,permission_id)
  select role_id,id from public.permissions
  where code in ('finance.payments','owner.transactions','payment.cancel');
  actor:=pg_temp.drawer_actor(role_id,v_branch,null);
  perform pg_temp.drawer_jwt(actor);
  insert into public.parties(party_type,name) values('PERSON',tag) returning id into owner_party;
  insert into public.owners(party_id,is_active) values(owner_party,true);

  foreach payment_kind in array array['OWNER_CONTRIBUTION','OWNER_WITHDRAWAL'] loop
    update public.owners set is_active=true where party_id=owner_party;
    flow:=case payment_kind when 'OWNER_CONTRIBUTION' then 'IN' else 'OUT' end;
    select r.id into strict reason_id from public.payment_reasons r
    where r.is_active and r.applies_to='PAYMENT' and r.gl_account_id is not null
      and r.payment_type=payment_kind order by r.id limit 1;
    insert into public.payments(branch_id,party_id,payment_type,reason_id,payment_date,status)
    values(v_branch,owner_party,payment_kind,reason_id,now(),'DRAFT') returning id into pay_id;
    insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,direction,line_type,payment_method)
    values(pay_id,bank_id,base_currency,4,flow,'PAYMENT','BANK_TRANSFER');
    set local role authenticated;
    posted:=public.post_payment(pay_id);
    begin
      perform public.post_payment(pay_id);
      raise exception 'Posted owner voucher was accepted again';
    exception when sqlstate 'ERP02' then null;
    end;
    reset role;
    if (select status from public.payments where id=pay_id) is distinct from 'POSTED'
       or (select count(*) from public.financial_transactions t where t.reference_type='PAYMENT'
           and t.reference_id=pay_id and t.financial_account_id=bank_id and t.direction=flow
           and t.currency_id=base_currency and t.amount=4 and t.pos_session_id is null)<>1 then
      raise exception 'Owner bank voucher did not produce exactly one unlinked bank movement';
    end if;
    posted_journal:=(posted->>'journal_id')::bigint;
    if (select count(*) from public.journal_entry_lines l where l.journal_entry_id=posted_journal)<>2 then
      raise exception 'Owner bank voucher did not create a two-line journal';
    end if;
    update public.owners set is_active=false where party_id=owner_party;
    set local role authenticated;
    reversed:=public.reverse_payment(pay_id,'Rollback-only owner bank voucher');
    begin
      perform public.reverse_payment(pay_id,'Replay');
      raise exception 'Owner voucher reversal was accepted again';
    exception when sqlstate 'ERP02' then null;
    end;
    reset role;
    reversal_id:=(reversed->>'reversal_payment_id')::bigint;
    reversal_journal:=(reversed->>'reversal_journal_id')::bigint;
    if (select status from public.payments where id=pay_id) is distinct from 'REVERSED'
       or (select count(*) from public.payments p where p.reversal_of_payment_id=pay_id)<>1
       or not exists(select 1 from public.journal_entries j where j.id=reversal_journal and j.reversal_of_id=posted_journal)
       or (select count(*) from public.financial_transactions t where t.reference_type='PAYMENT'
           and t.reference_id=reversal_id and t.financial_account_id=bank_id
           and t.direction<>flow and t.currency_id=base_currency and t.amount=4 and t.pos_session_id is null)<>1 then
      raise exception 'Owner bank voucher did not reverse exactly once after deactivation';
    end if;
  end loop;
end $owner_bank$;
