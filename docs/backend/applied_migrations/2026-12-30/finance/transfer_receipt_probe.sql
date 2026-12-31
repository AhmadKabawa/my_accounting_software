-- Isolated SQL probe on the registered 125 implementation. Test only.
begin;
set local statement_timeout='25s';
set local lock_timeout='3s';
do $test$
declare
  actor uuid;
  save_key uuid := gen_random_uuid();
  bad_key uuid := gen_random_uuid();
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
    perform public.save_money_transfer_draft(bad_key,src,dst,4,5,now());
    raise exception 'Different same-currency amounts accepted';
  exception when sqlstate 'ERP15' then null;
  end;
  if public.get_money_transfer_draft_receipt(bad_key) is not null then
    raise exception 'Failed request left receipt';
  end if;
  reset role;
  if (select count(*) from erp.money_transfer_draft_requests d where d.transfer_id=t.id)<>1
     or exists (select 1 from public.financial_transactions f where f.source_money_transfer_id=t.id)
     or exists (select 1 from public.journal_entries j where j.source_type='MONEY_TRANSFER' and j.source_id=t.id)
     or exists (select 1 from public.money_transfers m where m.reversal_of_id=t.id) then
    raise exception 'Unexpected financial effects or receipt count';
  end if;
  insert into erp.money_transfer_draft_requests(actor_id,request_id,request,transfer_id,transfer_uuid)
    values(actor,bad_key,'{}',-125,gen_random_uuid());
  set local role authenticated;
  begin
    perform public.get_money_transfer_draft_receipt(bad_key);
    raise exception 'Unavailable draft reported as recoverable';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics detail=pg_exception_detail;
    if detail is distinct from 'TRANSFER_REQUEST_UNAVAILABLE' then raise; end if;
  end;
  reset role;
end $test$;
select 'TRANSFER_125_POST_REGISTRATION_PASS' as outcome;
rollback;
