do $checks$
declare
  actor uuid;
  header jsonb;
  items jsonb;
  first_save jsonb;
  second_save jsonb;
  tag text := 'b70_'||left(replace(gen_random_uuid()::text,'-',''),16);
  request_key uuid:=gen_random_uuid();
  detail text;
  denied uuid:=gen_random_uuid();
begin
  select u.id into strict actor from public.users u join public.user_roles ur on ur.user_id=u.id
    join public.roles r on r.id=ur.role_id
    where u.is_active and r.is_active and r.code='SUPER_ADMIN' order by u.id limit 1;
  select jsonb_build_object('supplier_id',s.id,'branch_id',b.id,'currency_id',erp.base_currency_id(),
      'invoice_date',erp.local_date(),'exchange_rate',1,'notes',tag,'invoice_number',tag),
    jsonb_build_array(jsonb_build_object('variant_id',v.id,'warehouse_id',w.id,'quantity',2,'unit_cost',3))
  into strict header,items
    from public.suppliers s cross join public.product_variants v cross join public.branches b
    join public.warehouses w on w.branch_id=b.id
    where s.is_active and v.is_active and b.is_active and w.is_active
    order by b.id,s.id,w.id,v.id limit 1;
  perform set_config('request.jwt.claim.sub',actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  set local role authenticated;
  header:=header-'invoice_number';
  if public.get_purchase_invoice_draft_receipt(request_key) is not null then
    raise exception 'Unexpected invoice receipt before creation';
  end if;
  begin
    perform public.create_purchase_invoice_draft_once(request_key,header,items||jsonb_build_array(items->0||'{"quantity":0}'::jsonb));
    raise exception 'Invalid line accepted';
  exception when sqlstate 'ERP22' then null;
  end;
  begin
    perform public.create_purchase_invoice_draft_once(request_key,header,items);
    raise exception using errcode='ZX001',message='Abort after creation';
  exception when sqlstate 'ZX001' then null;
  end;
  if public.get_purchase_invoice_draft_receipt(request_key) is not null
     or exists (select 1 from public.purchase_invoices where notes=tag) then
    raise exception 'Failed or aborted request left an invoice or receipt';
  end if;
  first_save:=public.create_purchase_invoice_draft_once(request_key,header,items);
  second_save:=public.create_purchase_invoice_draft_once(request_key,header,items);
  if first_save->>'status' is distinct from 'DRAFT' or first_save->>'replayed' is distinct from 'false'
     or second_save is distinct from first_save||'{"replayed":true}'::jsonb
     or public.get_purchase_invoice_draft_receipt(request_key) is distinct from second_save then
    raise exception 'Unnumbered invoice receipt mismatch';
  end if;
  begin
    perform public.create_purchase_invoice_draft_once(request_key,header,items||items);
    raise exception 'Changed invoice payload accepted';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics detail=pg_exception_detail;
    if detail is distinct from 'INVOICE_REQUEST_CONFLICT' then raise; end if;
  end;
  perform set_config('request.jwt.claim.sub',denied::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',denied,'role','authenticated')::text,true);
  begin
    perform public.get_purchase_invoice_draft_receipt(request_key);
    raise exception 'Unprivileged invoice lookup accepted';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform public.create_purchase_invoice_draft_once(request_key,header,items);
    raise exception 'Unprivileged invoice creation accepted';
  exception when sqlstate 'ERP16' then null;
  end;
  perform set_config('request.jwt.claim.sub',actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  if public.get_purchase_invoice_draft_receipt(request_key) is distinct from second_save then
    raise exception 'Original actor could not recover the receipt';
  end if;
  reset role;
  if (select count(*) from erp.invoice_creation_receipts r where r.actor_id=actor and r.request_id=request_key)<>1
     or (select count(*) from public.purchase_invoices where notes=tag)<>1
     or (select count(*) from public.purchase_invoice_items where purchase_invoice_id=(first_save->>'invoice_id')::bigint)<>1
     or (select total_amount from public.purchase_invoices where id=(first_save->>'invoice_id')::bigint) is distinct from 6 then
    raise exception 'Unexpected invoice, line, total or receipt count';
  end if;
  insert into erp.invoice_creation_receipts(actor_id,request_id,invoice_id,invoice_uuid,branch_id,warehouses,request_digest)
    select actor,denied,-1,gen_random_uuid(),r.branch_id,r.warehouses,r.request_digest
      from erp.invoice_creation_receipts r where r.actor_id=actor and r.request_id=request_key;
  set local role authenticated;
  begin
    perform public.create_purchase_invoice_draft_once(denied,header,items);
    raise exception 'Missing invoice receipt allocated another invoice';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics detail=pg_exception_detail;
    if detail is distinct from 'INVOICE_REQUEST_UNAVAILABLE' then raise; end if;
  end;
  perform public.save_purchase_invoice_draft(null,header||jsonb_build_object('invoice_number',tag,'notes',tag||'_legacy'),items);
  reset role;
  if exists (select 1 from erp.invoice_creation_receipts r join public.purchase_invoices i on i.id=r.invoice_id
    where i.notes=tag||'_legacy') then raise exception 'Receipt capture leaked to legacy creation'; end if;
end $checks$;
