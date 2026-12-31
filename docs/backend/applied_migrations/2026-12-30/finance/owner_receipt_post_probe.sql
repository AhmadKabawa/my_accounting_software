-- SQL-simulated owner role, share, payment and posting integrity. Test only.
begin;
set local statement_timeout='25s';
set local lock_timeout='3s';
do $checks$
declare
  actor uuid;
  request_key uuid:=gen_random_uuid();
  tag text:='own_'||left(replace(gen_random_uuid()::text,'-',''),15);
  a public.financial_accounts%rowtype;
  reason bigint;
  owner_id bigint;
  party_id bigint;
  payment_id bigint;
  response jsonb;
  receipt jsonb;
  previous numeric;
  detail text;
  result text;
begin
  select u.id into strict actor from public.users u join public.user_roles ur on ur.user_id=u.id
    join public.roles r on r.id=ur.role_id
    where u.is_active and r.is_active and r.code='SUPER_ADMIN' order by u.id limit 1;
  select f.* into strict a from public.financial_accounts f
    where f.is_active and f.type='BANK' and f.currency_id=erp.base_currency_id()
      and f.gl_account_id is not null and f.branch_id is not null order by f.id limit 1;
  insert into public.payment_reasons(code,name,applies_to,payment_type,gl_account_id,is_active)
    select tag,tag,'PAYMENT','OWNER_CONTRIBUTION',r.gl_account_id,true from public.payment_reasons r
      where r.payment_type='OWNER_CONTRIBUTION' and r.is_active and r.gl_account_id is not null
      order by r.id limit 1 returning id into strict reason;
  perform set_config('request.jwt.claim.sub',actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  set local role authenticated;
  previous:=(public.owner_active_share()->>'total_percentage')::numeric;
  response:=public.save_party_role(null,jsonb_build_object('name',tag,'party_type','PERSON'),
     'OWNER',null,'{"ownership_percentage":1.2345}'::jsonb,null);
  owner_id:=(response->>'role_id')::bigint;
  party_id:=(response->>'party_id')::bigint;
  if (public.owner_active_share()->>'total_percentage')::numeric is distinct from previous+1.2345 then
    raise exception 'Unexpected owner share';
  end if;
  begin
    perform public.save_party_role(party_id,null,'OWNER',owner_id,
       jsonb_build_object('expected_updated_at',now()-interval '1 day','ownership_percentage',3),null);
    raise exception 'Stale owner revision accepted';
  exception when sqlstate 'ERP33' then null;
  end;
  response:=public.save_owner_payment_draft(request_key,owner_id,party_id,a.branch_id,'OWNER_CONTRIBUTION',
    now(),reason,a.id,a.currency_id,4,'BANK_TRANSFER');
  payment_id:=(response->>'payment_id')::bigint;
  receipt:=public.get_owner_payment_draft_receipt(request_key,a.branch_id);
  if receipt is distinct from public.save_owner_payment_draft(request_key,owner_id,party_id,a.branch_id,
       'OWNER_CONTRIBUTION',now(),reason,a.id,a.currency_id,4,'BANK_TRANSFER')
     or receipt->>'draft_matches' is distinct from 'true'
     or receipt->>'replayed' is distinct from 'true' then
    raise exception 'Owner retry mismatch';
  end if;
  begin
    perform public.save_owner_payment_draft(request_key,owner_id,party_id,a.branch_id,
       'OWNER_CONTRIBUTION',now(),reason,a.id,a.currency_id,5,'BANK_TRANSFER');
    raise exception 'Owner request conflict accepted';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics detail=pg_exception_detail;
    if detail is distinct from 'OWNER_DRAFT_REQUEST_CONFLICT' then raise; end if;
  end;
  reset role;
  update public.owners set is_active=false where id=owner_id;
  set local role authenticated;
  begin
    perform public.post_payment(payment_id);
    raise exception 'Inactive owner posted';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics detail=pg_exception_detail;
    if detail is distinct from 'OWNER_INACTIVE' then raise; end if;
  end;
  reset role;
  if exists (select 1 from public.financial_transactions f where f.source_payment_line_id=(receipt->>'payment_line_id')::bigint)
    or exists (select 1 from public.journal_entries j where j.source_type='PAYMENT' and j.source_id=payment_id) then
    raise exception 'Failed post left movements';
  end if;
  update public.owners set is_active=true where id=owner_id;
  update public.payment_reasons set is_active=false where id=reason;
  set local role authenticated;
  if public.get_owner_payment_draft_receipt(request_key,a.branch_id)->>'draft_matches' is distinct from 'false' then
    raise exception 'Disabled reason still ready';
  end if;
  begin
    perform public.post_payment(payment_id);
    result:='ACCEPTED';
  exception when sqlstate 'ERP17' or sqlstate 'ERP22' then result:=sqlstate;
  end;
  reset role;
  perform set_config('probe.owner_result',jsonb_build_object('inactive_reason_post',result,
      'status',(select status from public.payments where id=payment_id),
      'movements',(select count(*) from public.financial_transactions where source_payment_line_id=(receipt->>'payment_line_id')::bigint)
    )::text,true);
end $checks$;
select current_setting('probe.owner_result')::jsonb as outcome;
rollback;
