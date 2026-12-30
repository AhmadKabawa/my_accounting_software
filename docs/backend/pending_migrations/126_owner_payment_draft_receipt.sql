-- O-B6: atomic bank-only owner payment draft and private receipt.
begin;
set local lock_timeout = '4s';
set local search_path = pg_catalog, public;

do $baseline$
begin
  if to_regclass('erp.owner_payment_draft_receipts') is not null
     or to_regprocedure('erp.owner_payment_draft_reply(uuid,bigint)') is not null
     or to_regprocedure('public.get_owner_payment_draft_receipt(uuid,bigint)') is not null
     or to_regprocedure('public.save_owner_payment_draft(uuid,bigint,bigint,bigint,text,timestamp with time zone,bigint,bigint,bigint,numeric,text,text,text)') is not null
     or exists (
       select 1 from supabase_migrations.schema_migrations
       where version ~ '^126($|_)' or name in ('126_owner_payment_draft_receipt','owner_payment_draft_receipt')
     ) then raise exception '126 receipt contract is already registered or present'; end if;

  if exists (
    select 1 from (values
      ('erp.account_currency_guard()', 'f547fd6a96e73ba78eda61f9362408eb', true, 'v'),
      ('erp.b71_guard_document_status()', '23e3041480d006ee79268e457e494a35', false, 'v'),
      ('erp.can_access_branch(bigint,boolean)', 'bc694a87399cf14f640ed9c4044d66a0', true, 's'),
      ('erp.payment_line_fx_guard()', '605c149dba2f3a022aeb9deede4a0450', true, 'v'),
      ('erp.reason_guard()', '5cf2d0214f89f42b61fe7f2299a60d87', true, 'v'),
      ('erp.set_created_by()', 'c9329d0a68d683ab2c27656d6d42b360', false, 'v'),
      ('public.post_payment(bigint)', '8763710a7199003013f4587c4b227216', true, 'v'),
      ('public.reverse_payment(bigint,text)', '7a119e37c1668a491e302257e9bb559b', true, 'v')
    ) b(signature, digest, definer, volatility)
    left join pg_catalog.pg_proc p on p.oid=to_regprocedure(b.signature)
    where p.oid is null or md5(pg_get_functiondef(p.oid)) is distinct from b.digest
       or p.prosecdef is distinct from b.definer or p.provolatile::text is distinct from b.volatility
  ) then raise exception '126 deployed payment or branch baseline changed'; end if;

  if not exists (
    select 1 from pg_catalog.pg_trigger where tgrelid='public.payments'::regclass
      and tgfoid='erp.reason_guard()'::regprocedure and tgenabled='O'
  ) or not exists (
    select 1 from pg_catalog.pg_trigger where tgrelid='public.payment_lines'::regclass
      and tgfoid='erp.payment_line_fx_guard()'::regprocedure and tgenabled='O'
  ) or not has_function_privilege('authenticated','public.post_payment(bigint)','EXECUTE')
     or not has_function_privilege('authenticated','public.reverse_payment(bigint,text)','EXECUTE')
     or has_function_privilege('anon','public.post_payment(bigint)','EXECUTE')
     or has_function_privilege('anon','public.reverse_payment(bigint,text)','EXECUTE') then
    raise exception '126 payment triggers or client ACL changed';
  end if;
end $baseline$;

create table erp.owner_payment_draft_receipts (
  caller_id uuid not null,
  request_id uuid not null,
  branch_id bigint not null,
  payload jsonb not null,
  payment_id bigint not null unique,
  payment_line_id bigint not null unique,
  created_at timestamptz not null default now(),
  primary key (caller_id, request_id)
);

alter table erp.owner_payment_draft_receipts enable row level security;
revoke all on table erp.owner_payment_draft_receipts from public, anon, authenticated, service_role;

create function erp.owner_payment_draft_reply(p_request_id uuid, p_branch_id bigint)
returns jsonb
language plpgsql stable security invoker set search_path = ''
as $reply$
declare
  actor uuid := auth.uid();
  receipt erp.owner_payment_draft_receipts%rowtype;
  pay public.payments%rowtype;
  original_line public.payment_lines%rowtype;
  payload_matches boolean;
  draft_matches boolean;
begin
  if actor is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','يتطلب الطلب مستخدماً مصادقاً');
  end if;
  perform erp.require_perm(array['finance.payments']);
  perform erp.require_perm(array['owner.transactions']);
  if p_request_id is null or p_branch_id is null or p_branch_id <= 0 then
    perform erp.raise_err('ERP22','INVALID_STATE','طلب سند المالك غير صالح','OWNER_DRAFT_REQUEST_INVALID');
  end if;
  perform erp.require_branch(p_branch_id);
  select r.* into receipt from erp.owner_payment_draft_receipts r
    where r.caller_id=actor and r.request_id=p_request_id;
  if not found then
    return jsonb_build_object('status','ABSENT');
  end if;
  if receipt.branch_id <> p_branch_id then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','الطلب خارج نطاق الفرع','OWNER_DRAFT_SCOPE');
  end if;

  if not exists (
    select 1 from public.financial_accounts a
    where a.id=(receipt.payload->>'account_id')::bigint
      and (a.branch_id is null or a.branch_id=p_branch_id)
  ) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','حساب الطلب خارج نطاق الفرع','OWNER_DRAFT_SCOPE');
  end if;

  select p.* into pay from public.payments p where p.id=receipt.payment_id;
  if not found then
    perform erp.raise_err('ERP22','INVALID_STATE','السند المرتبط بالطلب غير متاح','OWNER_DRAFT_RECEIPT_GONE');
  end if;
  if pay.branch_id is distinct from p_branch_id or exists (
    select 1 from public.payment_lines l join public.financial_accounts a on a.id=l.financial_account_id
    where l.payment_id=pay.id and a.branch_id is not null and a.branch_id<>p_branch_id
  ) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','السند خارج نطاق الفرع','OWNER_DRAFT_SCOPE');
  end if;

  select l.* into original_line from public.payment_lines l
    where l.id=receipt.payment_line_id and l.payment_id=pay.id;
  payload_matches := original_line.id is not null
      and not exists (select 1 from public.payment_lines l where l.payment_id=pay.id and l.id<>receipt.payment_line_id)
      and not exists (select 1 from public.payment_allocations a where a.payment_id=pay.id)
      and pay.reversal_of_payment_id is null
      and pay.payment_context='REGULAR_PAYMENT'
      and original_line.line_type='PAYMENT' and original_line.parent_line_id is null
      and original_line.direction=(case when pay.payment_type='OWNER_WITHDRAWAL' then 'OUT' else 'IN' end)
      and jsonb_build_object(
        'owner_id',receipt.payload->'owner_id', 'party_id',pay.party_id,
        'branch_id',pay.branch_id, 'payment_type',pay.payment_type,
        'payment_epoch',extract(epoch from pay.payment_date), 'reason_id',pay.reason_id,
        'account_id',original_line.financial_account_id, 'currency_id',original_line.currency_id,
        'amount',original_line.amount, 'payment_method',original_line.payment_method,
        'reference_number',pay.reference_number, 'notes',pay.notes
      ) = receipt.payload;
  if pay.status='DRAFT' then
    draft_matches := payload_matches and pay.pos_session_id is null
      and exists (
        select 1 from public.owners o join public.parties p on p.id=o.party_id
        where o.id=(receipt.payload->>'owner_id')::bigint and o.party_id=pay.party_id
          and o.is_active and p.is_active
      )
      and exists (
        select 1 from public.financial_accounts a
        where a.id=original_line.financial_account_id and a.type='BANK' and a.is_active
          and a.bank_account_id is not null and a.gl_account_id is not null
          and a.currency_id=original_line.currency_id
      )
      and exists (
        select 1 from public.payment_reasons r
        where r.id=pay.reason_id and r.applies_to='PAYMENT' and r.payment_type=pay.payment_type
          and r.is_active and r.gl_account_id is not null
      );
  end if;
  return jsonb_build_object('payment_id',receipt.payment_id,'payment_line_id',receipt.payment_line_id,
    'status',pay.status,'payload_matches',payload_matches,'draft_matches',draft_matches,'replayed',true);
end $reply$;

create function public.get_owner_payment_draft_receipt(p_request_id uuid, p_branch_id bigint)
returns jsonb
language sql stable security definer set search_path = ''
as $lookup$
  select erp.owner_payment_draft_reply(p_request_id,p_branch_id)
$lookup$;

create function public.save_owner_payment_draft(
  p_request_id uuid, p_owner_id bigint, p_party_id bigint, p_branch_id bigint,
  p_payment_type text, p_payment_date timestamptz, p_reason_id bigint, p_account_id bigint,
  p_currency_id bigint, p_amount numeric, p_payment_method text,
  p_reference_number text default null, p_notes text default null
) returns jsonb
language plpgsql security definer set search_path = ''
as $save$
declare
  actor uuid := auth.uid();
  reference_note text := nullif(btrim(p_reference_number),'');
  note_text text := nullif(btrim(p_notes),'');
  request_body jsonb;
  saved_body jsonb;
  response jsonb;
  new_payment_id bigint;
  new_line_id bigint;
  currency_places integer;
begin
  if actor is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','يتطلب الطلب مستخدماً مصادقاً');
  end if;
  perform erp.require_perm(array['finance.payments']);
  perform erp.require_perm(array['owner.transactions']);
  if p_request_id is null or p_branch_id is null or p_branch_id<=0
     or p_owner_id is null or p_owner_id<=0 or p_party_id is null or p_party_id<=0
     or p_reason_id is null or p_reason_id<=0 or p_account_id is null or p_account_id<=0
     or p_currency_id is null or p_currency_id<=0 or p_payment_date is null or not isfinite(p_payment_date)
     or p_payment_type is null or p_payment_type not in ('OWNER_CONTRIBUTION','OWNER_WITHDRAWAL')
     or p_payment_method is null or p_payment_method not in ('BANK_TRANSFER','CHEQUE')
     or p_amount is null or p_amount<=0 or p_amount>=10000000000000000 or p_amount<>round(p_amount,4)
     or char_length(reference_note)>100 then
    perform erp.raise_err('ERP22','INVALID_STATE','بيانات سند المالك غير صالحة','OWNER_DRAFT_REQUEST_INVALID');
  end if;
  perform erp.require_branch(p_branch_id);

  request_body := jsonb_build_object(
    'owner_id',p_owner_id,'party_id',p_party_id,'branch_id',p_branch_id,
    'payment_type',p_payment_type,'payment_epoch',extract(epoch from p_payment_date),
    'reason_id',p_reason_id,'account_id',p_account_id,'currency_id',p_currency_id,
    'amount',p_amount,'payment_method',p_payment_method,'reference_number',reference_note,'notes',note_text
  );
  perform pg_advisory_xact_lock(hashtextextended('owner-payment-draft:'||actor::text||':'||p_request_id::text,0));
  response := erp.owner_payment_draft_reply(p_request_id,p_branch_id);
  if response->>'status'<>'ABSENT' then
    select r.payload into strict saved_body from erp.owner_payment_draft_receipts r
      where r.caller_id=actor and r.request_id=p_request_id;
    if saved_body is distinct from request_body then
      perform erp.raise_err('ERP22','REQUEST_ID_REUSED','تغيّرت بيانات طلب سند المالك','OWNER_DRAFT_REQUEST_CONFLICT');
    end if;
    return response;
  end if;

  perform 1 from public.owners o join public.parties p on p.id=o.party_id
    where o.id=p_owner_id and o.party_id=p_party_id and o.is_active and p.is_active for share of o,p;
  if not found then
    perform erp.raise_err('ERP22','INVALID_STATE','المالك غير متاح','OWNER_DRAFT_OWNER_UNAVAILABLE');
  end if;

  select c.decimal_places into currency_places
    from public.financial_accounts a join public.currencies c on c.id=a.currency_id
    where a.id=p_account_id and (a.branch_id is null or a.branch_id=p_branch_id)
      and a.type='BANK' and a.is_active and a.bank_account_id is not null and a.gl_account_id is not null
      and a.currency_id=p_currency_id and c.is_active for share of a,c;
  if not found then
    perform erp.raise_err('ERP20','ACCOUNT_TYPE_INVALID','الحساب البنكي غير متاح لهذا الفرع','OWNER_DRAFT_BANK_UNAVAILABLE');
  end if;
  if p_amount<>round(p_amount,currency_places) then
    perform erp.raise_err('ERP22','INVALID_STATE','دقة المبلغ غير صالحة','OWNER_DRAFT_AMOUNT_SCALE');
  end if;

  perform 1 from public.payment_reasons r
    where r.id=p_reason_id and r.applies_to='PAYMENT' and r.payment_type=p_payment_type
      and r.is_active and r.gl_account_id is not null for share;
  if not found then
    perform erp.raise_err('ERP17','REASON_MISMATCH','السبب لا يطابق نوع سند المالك','OWNER_DRAFT_REASON_MISMATCH');
  end if;

  insert into public.payments(party_id,branch_id,reason_id,payment_type,payment_context,status,
    payment_date,reference_number,notes,created_by)
  values(p_party_id,p_branch_id,p_reason_id,p_payment_type,'REGULAR_PAYMENT','DRAFT',
    p_payment_date,reference_note,note_text,actor) returning id into new_payment_id;
  insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,direction,line_type,payment_method)
  values(new_payment_id,p_account_id,p_currency_id,p_amount,
    case when p_payment_type='OWNER_WITHDRAWAL' then 'OUT' else 'IN' end,
    'PAYMENT',p_payment_method) returning id into new_line_id;
  insert into erp.owner_payment_draft_receipts(caller_id,request_id,branch_id,payload,payment_id,payment_line_id)
  values(actor,p_request_id,p_branch_id,request_body,new_payment_id,new_line_id);

  return jsonb_build_object('payment_id',new_payment_id,'payment_line_id',new_line_id,
    'status','DRAFT','payload_matches',true,'draft_matches',true,'replayed',false);
end $save$;

revoke execute on function erp.owner_payment_draft_reply(uuid,bigint) from public, anon, authenticated, service_role;
revoke execute on function public.get_owner_payment_draft_receipt(uuid,bigint) from public, anon, service_role;
revoke execute on function public.save_owner_payment_draft(uuid,bigint,bigint,bigint,text,timestamptz,bigint,bigint,bigint,numeric,text,text,text)
  from public, anon, service_role;
grant execute on function public.get_owner_payment_draft_receipt(uuid,bigint) to authenticated;
grant execute on function public.save_owner_payment_draft(uuid,bigint,bigint,bigint,text,timestamptz,bigint,bigint,bigint,numeric,text,text,text)
  to authenticated;

notify pgrst, 'reload schema';
commit;
