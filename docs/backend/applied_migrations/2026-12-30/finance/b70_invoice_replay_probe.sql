-- Characterisation of the existing invoice RPC. Test only. No posted document changes.
begin;
set local statement_timeout='25s';
set local lock_timeout='3s';
do $checks$
declare
  actor uuid;
  header jsonb;
  items jsonb;
  first_save jsonb;
  second_save jsonb;
  tag text := 'b70_'||left(replace(gen_random_uuid()::text,'-',''),16);
  constraint_name text;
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
  begin
    perform public.save_purchase_invoice_draft(null,header,items||jsonb_build_array(items->0||'{"quantity":0}'::jsonb));
    raise exception 'Invalid second line accepted';
  exception when sqlstate 'ERP22' then null;
  end;
  if exists (select 1 from public.purchase_invoices where notes=tag) then
    raise exception 'Failed save persisted an invoice';
  end if;
  first_save := public.save_purchase_invoice_draft(null,header,items);
  begin
    perform public.save_purchase_invoice_draft(null,header,items);
    raise exception 'Duplicate numbered invoice accepted';
  exception when unique_violation then
    get stacked diagnostics constraint_name=constraint_name;
    if constraint_name is distinct from 'ux_purchase_inv_supplier_number' then raise; end if;
  end;
  if (select count(*) from public.purchase_invoices where notes=tag)<>1 or
     (select count(*) from public.purchase_invoice_items where purchase_invoice_id=(first_save->>'invoice_id')::bigint)<>1 then
    raise exception 'Unexpected numbered invoice count';
  end if;
  header := header-'invoice_number';
  first_save := public.save_purchase_invoice_draft(null,header,items);
  second_save := public.save_purchase_invoice_draft(null,header,items);
  perform set_config('probe.b70_result',jsonb_build_object(
    'numbered_duplicate',constraint_name,
    'unnumbered_same_id',first_save->>'invoice_id'=second_save->>'invoice_id',
    'unnumbered_draft_count',(select count(*) from public.purchase_invoices
      where notes=tag and invoice_number is null and doc_status='DRAFT'))::text,true);
  reset role;
end $checks$;
select current_setting('probe.b70_result')::jsonb as outcome;
rollback;
