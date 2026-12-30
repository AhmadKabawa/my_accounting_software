-- Run after the candidate in the same transaction. Always end with ROLLBACK.
create function pg_temp.owner_receipt_actor(p_tag text,p_branch bigint,p_operate boolean,p_codes text[])
returns uuid language plpgsql as $fixture$
declare
  actor_id uuid := gen_random_uuid();
  role_id bigint;
  party_id bigint;
  employee_id bigint;
begin
  insert into public.roles(code,name) values(p_tag,p_tag) returning id into role_id;
  insert into public.role_permissions(role_id,permission_id)
    select role_id,id from public.permissions where code=any(p_codes);
  insert into auth.users(id,email,aud,role) values(actor_id,p_tag||'@example.invalid','authenticated','authenticated');
  insert into public.parties(party_type,name) values('PERSON',p_tag) returning id into party_id;
  insert into public.employees(party_id,branch_id,employee_code) values(party_id,p_branch,p_tag) returning id into employee_id;
  insert into public.users(id,employee_id,username,email) values(actor_id,employee_id,p_tag,p_tag||'@example.invalid');
  insert into public.user_roles(user_id,role_id) values(actor_id,role_id);
  insert into public.user_branch_access(user_id,branch_id,can_view,can_operate)
    values(actor_id,p_branch,true,p_operate);
  return actor_id;
end $fixture$;

do $test$
<<owner_receipt_test>>
declare
  tag text := 'o126_'||left(replace(gen_random_uuid()::text,'-',''),14);
  bank public.financial_accounts%rowtype;
  original_bank public.bank_accounts%rowtype;
  other_branch bigint;
  reason_in bigint;
  reason_out bigint;
  owner_id bigint;
  owner_party bigint;
  allowed uuid;
  viewer uuid;
  other_actor uuid;
  coworker uuid;
  denied_actor uuid;
  no_owner_perm uuid;
  no_finance_perm uuid;
  request_id uuid := gen_random_uuid();
  withdrawn_request uuid := gen_random_uuid();
  failure_id uuid := gen_random_uuid();
  missing_id uuid := gen_random_uuid();
  at_time timestamptz := now();
  receipt jsonb;
  retry jsonb;
  pid bigint;
  lid bigint;
  changed_id bigint;
  foreign_code text;
  foreign_currency bigint;
  foreign_bank bigint;
  foreign_account bigint;
  detail text;
begin
  select a.* into strict bank from public.financial_accounts a
    where a.type='BANK' and a.is_active and a.bank_account_id is not null and a.gl_account_id is not null
      and a.branch_id is not null and a.currency_id=erp.base_currency_id() order by id limit 1;
  select a.* into strict original_bank from public.bank_accounts a where a.id=bank.bank_account_id;
  select b.id into strict other_branch from public.branches b where b.is_active and b.id<>bank.branch_id order by id limit 1;
  select r.id into strict reason_in from public.payment_reasons r
    where r.payment_type='OWNER_CONTRIBUTION' and r.applies_to='PAYMENT' and r.is_active and r.gl_account_id is not null
    order by id limit 1;
  select r.id into strict reason_out from public.payment_reasons r
    where r.payment_type='OWNER_WITHDRAWAL' and r.applies_to='PAYMENT' and r.is_active and r.gl_account_id is not null
    order by id limit 1;
  insert into public.parties(party_type,name) values('PERSON',tag||'own') returning id into owner_party;
  insert into public.owners(party_id,ownership_percentage,is_active) values(owner_party,33,true) returning id into owner_id;
  allowed := pg_temp.owner_receipt_actor(tag||'a',bank.branch_id,true,array['owner.transactions','finance.payments','payment.cancel']);
  viewer := pg_temp.owner_receipt_actor(tag||'v',bank.branch_id,false,array['owner.transactions','finance.payments']);
  other_actor := pg_temp.owner_receipt_actor(tag||'o',other_branch,true,array['owner.transactions','finance.payments']);
  coworker := pg_temp.owner_receipt_actor(tag||'c',bank.branch_id,true,array['owner.transactions','finance.payments']);
  no_owner_perm := pg_temp.owner_receipt_actor(tag||'x',bank.branch_id,true,array['finance.payments']);
  no_finance_perm := pg_temp.owner_receipt_actor(tag||'y',bank.branch_id,true,array['owner.transactions']);
  select 'Q'||chr(x)||chr(y) into strict foreign_code
    from generate_series(65,90) x cross join generate_series(65,90) y
    where not exists (select 1 from public.currencies c where c.code='Q'||chr(x)||chr(y))
    order by x,y limit 1;
  insert into public.currencies(code,name,decimal_places) values(foreign_code,tag||'FX',2) returning id into foreign_currency;
  insert into public.bank_accounts(bank_id,branch_id,currency_id,account_name)
    values(original_bank.bank_id,bank.branch_id,foreign_currency,tag||'bank') returning id into foreign_bank;
  insert into public.financial_accounts(name,type,currency_id,branch_id,bank_account_id,gl_account_id)
    values(tag||'account','BANK',foreign_currency,bank.branch_id,foreign_bank,bank.gl_account_id) returning id into foreign_account;

  if has_table_privilege('authenticated','erp.owner_payment_draft_receipts','SELECT')
     or has_table_privilege('authenticated','erp.owner_payment_draft_receipts','INSERT')
     or has_function_privilege('authenticated','erp.owner_payment_draft_reply(uuid,bigint)','EXECUTE')
     or has_function_privilege('anon','public.get_owner_payment_draft_receipt(uuid,bigint)','EXECUTE') then
    raise exception 'Private receipt or anonymous endpoint unexpectedly accessible';
  end if;

  set local role authenticated;
  perform set_config('request.jwt.claim.sub',allowed::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',allowed,'role','authenticated')::text,true);
  if public.get_owner_payment_draft_receipt(request_id,bank.branch_id)<>jsonb_build_object('status','ABSENT') then
    raise exception 'Unknown receipt did not return ABSENT';
  end if;
  receipt := public.save_owner_payment_draft(request_id,owner_id,owner_party,bank.branch_id,'OWNER_CONTRIBUTION',at_time,
    reason_in,bank.id,bank.currency_id,4.000,'BANK_TRANSFER','  '||tag||'deposit  ','  bank receipt  ');
  pid := (receipt->>'payment_id')::bigint;
  lid := (receipt->>'payment_line_id')::bigint;
  if receipt->>'status'<>'DRAFT' or receipt->>'replayed'<>'false'
     or receipt->>'draft_matches'<>'true' or receipt->>'payload_matches'<>'true' then
    raise exception 'Creation result did not identify a new matching draft';
  end if;
  retry := public.save_owner_payment_draft(request_id,owner_id,owner_party,bank.branch_id,'OWNER_CONTRIBUTION',at_time,
    reason_in,bank.id,bank.currency_id,4,'BANK_TRANSFER',tag||'deposit','bank receipt');
  if retry <> (receipt||jsonb_build_object('replayed',true))
    or public.get_owner_payment_draft_receipt(request_id,bank.branch_id) <> retry then
    raise exception 'Matching create retry and read did not reproduce receipt';
  end if;
  begin
    perform public.save_owner_payment_draft(request_id,owner_id,owner_party,bank.branch_id,'OWNER_CONTRIBUTION',at_time,
      reason_in,bank.id,bank.currency_id,5,'BANK_TRANSFER',tag||'deposit','bank receipt');
    raise exception 'Changed amount accepted under an existing request';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics detail=pg_exception_detail;
    if detail is distinct from 'OWNER_DRAFT_REQUEST_CONFLICT' then raise; end if;
  end;
  begin
    perform public.save_owner_payment_draft(failure_id,owner_id,owner_party,bank.branch_id,'OWNER_CONTRIBUTION',at_time,
      reason_in,foreign_account,foreign_currency,4,'BANK_TRANSFER',tag||'fxfailure');
    raise exception 'Expected a failed line INSERT without any approved FX quote';
  exception when sqlstate 'ERP15' then null;
  end;
  if public.get_owner_payment_draft_receipt(failure_id,bank.branch_id)->>'status'<>'ABSENT' then
    raise exception 'Failed line INSERT leaked an owner receipt';
  end if;
  begin
    perform public.save_owner_payment_draft(failure_id,owner_id,owner_party,bank.branch_id,'OWNER_CONTRIBUTION',at_time,
      reason_out,bank.id,bank.currency_id,4,'BANK_TRANSFER',tag||'wrongreason');
    raise exception 'Wrong owner reason accepted';
  exception when sqlstate 'ERP17' then null;
  end;

  retry := public.save_owner_payment_draft(withdrawn_request,owner_id,owner_party,bank.branch_id,'OWNER_WITHDRAWAL',at_time,
    reason_out,bank.id,bank.currency_id,4,'CHEQUE',tag||'withdrawal');
  changed_id := (retry->>'payment_id')::bigint;
  if not exists (select 1 from public.payment_lines l where l.payment_id=changed_id
      and l.direction='OUT' and l.payment_method='CHEQUE' and l.line_type='PAYMENT') then
    raise exception 'Withdrawal line did not preserve the requested cheque contract';
  end if;
  update public.payments set notes='changed by the normal draft editor' where id=changed_id;
  retry := public.get_owner_payment_draft_receipt(withdrawn_request,bank.branch_id);
  if retry->>'draft_matches'<>'false' or retry->>'payload_matches'<>'false' then
    raise exception 'An altered draft was reported as safe to resume';
  end if;

  foreach denied_actor in array array[viewer,no_owner_perm,no_finance_perm,other_actor] loop
    perform set_config('request.jwt.claim.sub',denied_actor::text,true);
    perform set_config('request.jwt.claims',jsonb_build_object('sub',denied_actor,'role','authenticated')::text,true);
    begin
      perform public.get_owner_payment_draft_receipt(request_id,bank.branch_id);
      raise exception 'Unqualified actor received a receipt';
    exception when sqlstate 'ERP16' then null;
    end;
  end loop;
  perform set_config('request.jwt.claim.sub',other_actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',other_actor,'role','authenticated')::text,true);
  if public.get_owner_payment_draft_receipt(request_id,other_branch)->>'status'<>'ABSENT' then
    raise exception 'Another actor retrieved a receipt using its UUID';
  end if;
  perform set_config('request.jwt.claim.sub',coworker::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',coworker,'role','authenticated')::text,true);
  if public.get_owner_payment_draft_receipt(request_id,bank.branch_id)->>'status'<>'ABSENT' then
    raise exception 'A coworker in the same branch retrieved another actor receipt';
  end if;
  reset role;

  if (select count(*) from public.payments p where p.reference_number=tag||'deposit')<>1
     or (select count(*) from public.payment_lines l where l.payment_id=pid and l.id=lid and l.direction='IN')<>1
     or (select count(*) from erp.owner_payment_draft_receipts r where r.caller_id=allowed)<>2
     or exists (select 1 from public.payments p where p.reference_number in (tag||'fxfailure',tag||'wrongreason'))
     or exists (select 1 from public.financial_transactions t where t.source_payment_line_id=lid) then
    raise exception 'Atomic draft invariants failed';
  end if;

  insert into erp.owner_payment_draft_receipts(caller_id,request_id,branch_id,payload,payment_id,payment_line_id)
    select r.caller_id,missing_id,r.branch_id,r.payload,-12600001,-12600002
    from erp.owner_payment_draft_receipts r where r.caller_id=allowed and r.request_id=owner_receipt_test.request_id;

  set local role authenticated;
  perform set_config('request.jwt.claim.sub',allowed::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',allowed,'role','authenticated')::text,true);
  begin
    perform public.save_owner_payment_draft(missing_id,owner_id,owner_party,bank.branch_id,'OWNER_CONTRIBUTION',at_time,
      reason_in,bank.id,bank.currency_id,4,'BANK_TRANSFER',tag||'deposit','bank receipt');
    raise exception 'A missing document was recreated on retry';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics detail=pg_exception_detail;
    if detail is distinct from 'OWNER_DRAFT_RECEIPT_GONE' then raise; end if;
  end;
  perform public.post_payment(pid);
  retry := public.get_owner_payment_draft_receipt(request_id,bank.branch_id);
  if retry->>'status'<>'POSTED' or retry->>'payload_matches'<>'true' or retry->>'draft_matches' is not null then
    raise exception 'Existing post did not reconcile against original receipt';
  end if;
  begin
    perform public.post_payment(pid);
    raise exception 'Posted payment accepted a second post';
  exception when sqlstate 'ERP02' then null;
  end;
  perform public.reverse_payment(pid,'rollback-only verification');
  if public.get_owner_payment_draft_receipt(request_id,bank.branch_id)->>'status'<>'REVERSED' then
    raise exception 'Existing reversal did not reconcile against original receipt';
  end if;
  reset role;
  if (select count(*) from public.financial_transactions t where t.source_payment_line_id=lid)<>1 then
    raise exception 'Repeated post produced more than one original financial movement';
  end if;
  perform set_config('request.jwt.claim.sub','',true);
  perform set_config('request.jwt.claims','{}',true);
  update public.user_branch_access a set can_operate=false where a.user_id=allowed and a.branch_id=bank.branch_id;
  set local role authenticated;
  perform set_config('request.jwt.claim.sub',allowed::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',allowed,'role','authenticated')::text,true);
  begin
    perform public.get_owner_payment_draft_receipt(request_id,bank.branch_id);
    raise exception 'Original actor recovered after branch operating access was withdrawn';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;
end $test$;

select 'OWNER_PAYMENT_DRAFT_RECEIPT_SQL_PASS' as outcome;
