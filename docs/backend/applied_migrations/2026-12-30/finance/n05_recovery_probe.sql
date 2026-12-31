-- Post-registration SQL, without reinstalling migration 124. Test only.
begin;
set local statement_timeout='25s';
set local lock_timeout='3s';
do $checks$
declare
  actor uuid;
  request_key uuid:=gen_random_uuid();
  header jsonb;
  items jsonb;
  branch bigint;
  saved jsonb;
  recovered bigint;
begin
  select u.id into strict actor from public.users u join public.user_roles ur on ur.user_id=u.id
    join public.roles r on r.id=ur.role_id
    where u.is_active and r.is_active and r.code='SUPER_ADMIN' order by u.id limit 1;
  select p.branch_id,jsonb_build_object('request_id',request_key,'purchase_invoice_id',p.id,
     'warehouse_id',w.id,'return_date',now(),'return_reason','N05 test','settlement_method','SUPPLIER_CREDIT'),
    jsonb_build_array(jsonb_build_object('purchase_invoice_item_id',i.id,'quantity',1))
    into strict branch,header,items
    from public.purchase_invoices p join public.purchase_invoice_items i on i.purchase_invoice_id=p.id
    join public.warehouses w on w.branch_id=p.branch_id and w.is_active
    where p.doc_status='POSTED' and i.quantity-coalesce((
      select sum(x.quantity) from public.purchase_return_items x join public.purchase_returns r on r.id=x.purchase_return_id
      where r.status='POSTED' and x.purchase_invoice_item_id=i.id
    ),0)>=1 order by p.id,i.id,w.id limit 1;
  perform set_config('request.jwt.claim.sub',actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  set local role authenticated;
  begin
    perform public.save_purchase_return_draft(null,header,items);
    raise exception using errcode='ZX001',message='Abort before commit';
  exception when sqlstate 'ZX001' then null;
  end;
  if exists (select 1 from public.recover_purchase_return_drafts(branch,request_key)) then
    raise exception 'Found aborted receipt';
  end if;
  saved:=public.save_purchase_return_draft(null,header,items);
  select r.id into strict recovered from public.recover_purchase_return_drafts(branch,request_key) r;
  if recovered is distinct from (saved->>'id')::bigint
     or public.save_purchase_return_draft(null,header,items) is distinct from saved
     or public.save_purchase_return_draft(null,header||'{"return_reason":"ignored"}'::jsonb,items) is distinct from saved
     or (select return_reason from public.purchase_returns where id=recovered) is distinct from 'N05 test' then
    raise exception 'N05 original identity or content mismatch';
  end if;
  begin
    perform 1 from public.recover_purchase_return_drafts(branch,request_key,recovered,1);
    raise exception 'Combined key and cursor accepted';
  exception when sqlstate 'ERP22' then null;
  end;
  reset role;
  if (select count(*) from erp.purchase_return_recovery_receipts r where r.request_id=request_key)<>1 then
    raise exception 'N05 receipt count mismatch';
  end if;
end $checks$;
select 'N05_POST_REGISTRATION_PASS' as outcome;
rollback;
