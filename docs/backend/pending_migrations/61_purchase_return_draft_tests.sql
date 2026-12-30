-- Owner-run on a disposable test database after 61. All writes are rolled back.
-- Requires the test super-admin and a posted purchase with one returnable item.
begin;
do $$
declare
  actor constant uuid := 'e509914b-a309-4da1-8dab-210860c32e35';
  v_line record;
  source_cost numeric;
  invoice public.purchase_invoices;
  header jsonb;
  items jsonb;
  saved jsonb;
  saved_id bigint;
  bad_request uuid := gen_random_uuid();
  rejected boolean := false;
begin
  if has_function_privilege('anon','public.save_purchase_return_draft(bigint,jsonb,jsonb)','execute')
     or not has_function_privilege('authenticated','public.save_purchase_return_draft(bigint,jsonb,jsonb)','execute')
     or (select prosecdef from pg_proc
         where oid='public.save_purchase_return_draft(bigint,jsonb,jsonb)'::regprocedure) then
    raise exception 'incorrect RPC privileges or security mode';
  end if;
  perform set_config('request.jwt.claims', jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  set local role authenticated;
  select l.id, l.purchase_invoice_id, l.warehouse_id, l.variant_id, l.quantity into v_line
  from public.purchase_invoice_items l
  join public.purchase_invoices i on i.id=l.purchase_invoice_id
  join public.warehouses w on w.id=l.warehouse_id
  where i.doc_status='POSTED' and w.is_active
    and l.quantity >= 0.0001 and not exists (
      select 1 from public.purchase_return_items ri
      join public.purchase_returns r on r.id=ri.purchase_return_id
      where ri.purchase_invoice_item_id=l.id and r.status='POSTED'
    )
  order by l.id limit 1;
  if not found then raise exception 'posted purchase fixture missing'; end if;
  select unit_cost into source_cost from public.v_purchase_items_costs where id=v_line.id;
  if source_cost is null then raise exception 'authorized cost view returned no cost'; end if;
  select * into invoice from public.purchase_invoices where id=v_line.purchase_invoice_id;

  header := jsonb_build_object('request_id',gen_random_uuid(),'purchase_invoice_id',invoice.id,
    'warehouse_id',v_line.warehouse_id,'return_date',now(),'return_reason','Test draft',
    'settlement_method','SUPPLIER_CREDIT');
  items := jsonb_build_array(jsonb_build_object('purchase_invoice_item_id',v_line.id,'quantity','0.0001'));
  saved := public.save_purchase_return_draft(null,header,items);
  saved_id := (saved->>'id')::bigint;
  if not exists (
    select 1 from public.purchase_returns r join public.purchase_return_items l on l.purchase_return_id=r.id
    where r.id=saved_id and r.status='DRAFT' and r.subtotal=0 and
      r.supplier_id=invoice.supplier_id and r.currency_id=invoice.currency_id and
      l.variant_id=v_line.variant_id and l.quantity=0.0001
  ) then raise exception 'draft did not preserve invoice provenance, cost and status'; end if;
  if (public.save_purchase_return_draft(null,header,items)->>'id')::bigint <> saved_id then
    raise exception 'create replay created another draft';
  end if;

  begin
    perform public.save_purchase_return_draft(null,header||jsonb_build_object('request_id',bad_request),items||items);
  exception when others then
    if sqlstate <> 'ERP22' then raise; end if;
    rejected := true;
  end;
  if not rejected or exists(select 1 from public.purchase_returns where draft_request_id=bad_request) then
    raise exception 'duplicate line was accepted or left a partial header';
  end if;

  rejected := false;
  begin
    perform public.save_purchase_return_draft(saved_id,
      header||jsonb_build_object('updated_at',saved->>'updated_at','return_reason','Must roll back'),
      jsonb_build_array((items->0)||jsonb_build_object('unit_cost',999999)));
  exception when others then
    if sqlstate <> 'ERP22' then raise; end if;
    rejected := true;
  end;
  if not rejected or not exists (
    select 1 from public.purchase_returns r join public.purchase_return_items l on l.purchase_return_id=r.id
    where r.id=saved_id and r.return_reason='Test draft' and l.quantity=0.0001
  ) then raise exception 'client cost was accepted or replacement was not atomic'; end if;

  rejected := false;
  begin
    perform public.save_purchase_return_draft(saved_id,
      header||jsonb_build_object('updated_at',(saved->>'updated_at')::timestamptz-interval '1 second'),
      items);
  exception when others then
    if sqlstate <> 'ERP22' then raise; end if;
    rejected := true;
  end;
  if not rejected then raise exception 'stale return version accepted'; end if;
  saved := public.save_purchase_return_draft(saved_id,header||jsonb_build_object('updated_at', saved->>'updated_at','return_reason','Valid edit'),items);
  if not exists(select 1 from public.purchase_returns where id=saved_id and return_reason='Valid edit') then raise exception 'valid edit missing'; end if;
  -- The cost view exposes invoice lines only. Inspect persisted return cost as fixture administrator AFTER the authenticated operations.
  reset role;
  if not exists(select 1 from public.purchase_return_items where purchase_return_id=saved_id and unit_cost=source_cost and total_cost=round(source_cost*0.0001,4)) then raise exception 'persisted cost mismatch'; end if;
end
$$;
rollback;
