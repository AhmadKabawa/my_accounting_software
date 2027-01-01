-- Append to the proposal in the same disposable test transaction, before rollback.
-- No account, password or role creation. Claims are SQL simulations only.
do $test$
declare
  actor uuid;
  denied uuid := gen_random_uuid();
  save_key uuid := gen_random_uuid();
  cancel_key uuid := gen_random_uuid();
  src bigint;
  dst bigint;
  t public.money_transfers%rowtype;
  reply jsonb;
  retry jsonb;
  detail text;
begin
  select u.id into strict actor from public.users u join public.user_roles ur on ur.user_id=u.id
    join public.roles r on r.id=ur.role_id
    where u.is_active and r.is_active and r.code='SUPER_ADMIN' order by u.id limit 1;
  select a.id,b.id into strict src,dst from public.financial_accounts a
    join public.financial_accounts b on b.currency_id=a.currency_id and a.id<>b.id
    where a.is_active and b.is_active and a.type='CASH' and b.type='BANK'
    order by a.id,b.id limit 1;
  perform set_config('request.jwt.claim.sub',actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  set local role authenticated;
  reply := public.save_money_transfer_draft(save_key,src,dst,4,4,now());
  select * into strict t from public.money_transfers where id=(reply->>'transfer_id')::bigint;
  retry := public.save_money_transfer_draft(save_key,src,dst,4,4,now());
  if retry is distinct from public.get_money_transfer_draft_receipt(save_key)
     or retry is distinct from jsonb_build_object('transfer_id',t.id,'status','DRAFT','replayed',true) then
    raise exception '125 replay or receipt mismatch';
  end if;
  begin
    perform public.save_money_transfer_draft(save_key,src,dst,5,5,now());
    raise exception 'Changed draft replay accepted';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics detail=pg_exception_detail;
    if detail is distinct from 'TRANSFER_REQUEST_CONFLICT' then raise; end if;
  end;
  begin
    update public.money_transfers set status='CANCELLED' where id=t.id;
    raise exception 'Direct cancellation should reject the new row';
  exception when insufficient_privilege then null;
  end;
  perform set_config('request.jwt.claim.sub',denied::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',denied,'role','authenticated')::text,true);
  begin
    perform public.cancel_money_transfer_draft(cancel_key,t.id,t.uuid,t.updated_at);
    raise exception 'No-permission cancellation accepted';
  exception when sqlstate 'ERP16' then null;
  end;
  perform set_config('request.jwt.claim.sub',actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  begin
    perform public.cancel_money_transfer_draft(cancel_key,t.id,gen_random_uuid(),t.updated_at);
    raise exception 'Wrong transfer identity accepted';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform public.cancel_money_transfer_draft(cancel_key,t.id,t.uuid,t.updated_at - interval '1 second');
    raise exception 'Stale cancellation accepted';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics detail=pg_exception_detail;
    if detail is distinct from 'TRANSFER_CANCEL_STALE' then raise; end if;
  end;
  begin
    perform public.cancel_money_transfer_draft(cancel_key,t.id,t.uuid,t.updated_at);
    raise exception using errcode='ZX001', message='Abort after cancellation';
  exception when sqlstate 'ZX001' then null;
  end;
  reset role;
  if (select m.status from public.money_transfers m where m.id=t.id) is distinct from 'DRAFT'
     or exists (select 1 from erp.money_transfer_cancel_receipts c where c.transfer_id=t.id) then
    raise exception 'Aborted request left a cancellation or receipt';
  end if;
  set local role authenticated;
  reply := public.cancel_money_transfer_draft(cancel_key,t.id,t.uuid,t.updated_at);
  retry := public.cancel_money_transfer_draft(cancel_key,t.id,t.uuid,t.updated_at);
  if reply->>'status' is distinct from 'CANCELLED' or reply->>'replayed' is distinct from 'false'
     or retry is distinct from reply||jsonb_build_object('replayed',true)
     or public.get_money_transfer_draft_receipt(save_key)->>'status' is distinct from 'CANCELLED' then
    raise exception 'Cancellation replay or draft status mismatch';
  end if;
  begin
    perform public.cancel_money_transfer_draft(cancel_key,t.id,t.uuid,t.updated_at + interval '1 second');
    raise exception 'Changed cancellation replay accepted';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics detail=pg_exception_detail;
    if detail is distinct from 'TRANSFER_CANCEL_CONFLICT' then raise; end if;
  end;
  begin
    perform public.cancel_money_transfer_draft(gen_random_uuid(),t.id,t.uuid,t.updated_at);
    raise exception 'Duplicate cancellation accepted';
  exception when sqlstate 'ERP02' then null;
  end;
  begin
    perform public.post_money_transfer(t.id);
    raise exception 'Cancelled transfer posted';
  exception when sqlstate 'ERP02' then null;
  end;
  reset role;
  if (select count(*) from erp.money_transfer_cancel_receipts c where c.transfer_id=t.id)<>1
     or (select count(*) from erp.money_transfer_draft_requests d where d.transfer_id=t.id)<>1
     or exists (select 1 from public.financial_transactions f where f.source_money_transfer_id=t.id)
     or exists (select 1 from public.journal_entries j where j.source_type='MONEY_TRANSFER' and j.source_id=t.id)
     or exists (select 1 from public.money_transfers m where m.reversal_of_id=t.id) then
    raise exception 'Unexpected financial effects or receipt count';
  end if;
end $test$;
