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
  detail text;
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
  response:=public.save_party_role(null,jsonb_build_object('name',tag,'party_type','PERSON'),
     'OWNER',null,'{"ownership_percentage":1.2345}'::jsonb,null);
  owner_id:=(response->>'role_id')::bigint;
  party_id:=(response->>'party_id')::bigint;
  response:=public.save_owner_payment_draft(request_key,owner_id,party_id,a.branch_id,'OWNER_CONTRIBUTION',
    now(),reason,a.id,a.currency_id,4,'BANK_TRANSFER');
  payment_id:=(response->>'payment_id')::bigint;
  receipt:=public.get_owner_payment_draft_receipt(request_key,a.branch_id);
  reset role;
  for n in 1..2 loop
    update public.payment_reasons set is_active=n=2,
      payment_type=case n when 1 then 'OWNER_CONTRIBUTION' else 'OWNER_WITHDRAWAL' end where id=reason;
    set local role authenticated;
    if public.get_owner_payment_draft_receipt(request_key,a.branch_id)->>'draft_matches' is distinct from 'false' then
      raise exception 'Unexpected owner readiness';
    end if;
    begin
      perform public.post_payment(payment_id);
      raise exception 'Invalid owner reason accepted';
    exception when sqlstate 'ERP17' then
      get stacked diagnostics detail=pg_exception_detail;
      if detail is distinct from 'OWNER_REASON_UNAVAILABLE' then raise; end if;
    end;
    reset role;
    if (select status from public.payments where id=payment_id) is distinct from 'DRAFT'
      or exists (select 1 from public.financial_transactions f where f.source_payment_line_id=(receipt->>'payment_line_id')::bigint)
      or exists (select 1 from public.journal_entries j where j.source_type='PAYMENT' and j.source_id=payment_id) then
      raise exception 'Rejected owner payment left effects';
    end if;
  end loop;
  update public.payment_reasons set is_active=true,payment_type='OWNER_CONTRIBUTION' where id=reason;
  set local role authenticated;
  perform public.post_payment(payment_id);
  begin
    perform public.post_payment(payment_id);
    raise exception 'Repeated post succeeded';
  exception when sqlstate 'ERP02' then null;
  end;
  reset role;
  if (select status from public.payments where id=payment_id) is distinct from 'POSTED'
    or (select count(*) from public.financial_transactions f where f.source_payment_line_id=(receipt->>'payment_line_id')::bigint)<>1
    or (select count(*) from public.journal_entries j where j.source_type='PAYMENT' and j.source_id=payment_id and j.status='POSTED')<>1 then
    raise exception 'Unexpected owner payment effects';
  end if;
end $checks$;
