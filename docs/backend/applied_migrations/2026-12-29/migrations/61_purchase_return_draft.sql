alter table public.purchase_returns add column draft_request_id uuid;
alter table public.purchase_returns add constraint purchase_returns_draft_request_key
  unique (draft_request_id);

-- Serialize cash-refund allocations for one purchase draft. Customer returns
-- and allocations on posted purchase returns keep the existing payment rules.
create function erp.guard_purchase_draft_refund() returns trigger
language plpgsql security definer set search_path to ''
as $guard$
declare
  v_return_id bigint;
begin
  if new.purchase_return_id is null or new.allocation_type <> 'REFUND' then
    return new;
  end if;
  if exists (select 1 from public.payments
      where id=new.payment_id and reversal_of_payment_id is not null) then
    return new;
  end if;
  select id into v_return_id from public.purchase_returns
    where id=new.purchase_return_id and status='DRAFT' and settlement_method='CASH_REFUND'
      and erp.can_access_branch(branch_id, true)
    for update;
  if found and exists (
    select 1 from public.payment_allocations a join public.payments p on p.id=a.payment_id
    where a.purchase_return_id=v_return_id and a.allocation_type='REFUND'
      and p.id<>new.payment_id and p.payment_type='REFUND'
      and p.status in ('DRAFT','POSTED','REVERSED') and p.reversal_of_payment_id is null
  ) then
    perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','A supplier refund voucher already exists');
  end if;
  return new;
end
$guard$;

revoke all on function erp.guard_purchase_draft_refund() from public, anon, authenticated;
create trigger trg_purchase_draft_refund_unique
before insert or update of purchase_return_id,payment_id,allocation_type
on public.payment_allocations for each row
execute function erp.guard_purchase_draft_refund();

-- Costs are read through public.v_purchase_items_costs (costs.view + branch),
-- because authenticated has no column SELECT on unit_cost/total_cost.
create function public.save_purchase_return_draft(
  p_return_id bigint, p_header jsonb, p_items jsonb
) returns jsonb
language plpgsql security invoker set search_path to ''
as $function$
declare
  v_return public.purchase_returns;
  v_invoice public.purchase_invoices;
  v_line record;
  v_warehouse public.warehouses;
  v_request uuid := (p_header->>'request_id')::uuid;
  v_invoice_id bigint := (p_header->>'purchase_invoice_id')::bigint;
  v_warehouse_id bigint := (p_header->>'warehouse_id')::bigint;
  v_version timestamptz := (p_header->>'updated_at')::timestamptz;
  v_date timestamptz := (p_header->>'return_date')::timestamptz;
  v_payment bigint := (p_header->>'refund_payment_id')::bigint;
  v_reason text := nullif(btrim(p_header->>'return_reason'), '');
  v_method text := p_header->>'settlement_method';
  v_item jsonb;
  v_quantity numeric;
  v_posted numeric;
  v_total numeric := 0;
begin
  perform erp.require_perm(array['purchasing.return']);
  perform erp.require_perm(array['costs.view']);
  if jsonb_typeof(p_header) is distinct from 'object'
    or jsonb_typeof(p_items) is distinct from 'array'
    or exists (select 1 from jsonb_object_keys(p_header) as h(key)
      where key not in ('request_id','purchase_invoice_id','warehouse_id',
        'return_date','return_reason','settlement_method','notes','updated_at','refund_payment_id','check_refund_service'))
  then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid return draft payload');
  end if;

  if p_return_id is not null then
    select * into v_return from public.purchase_returns where id=p_return_id for update;
    if not found then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','Return inaccessible');
    end if;
    perform erp.require_branch(v_return.branch_id);
    perform erp.require_warehouse(v_return.warehouse_id);
    if v_return.status <> 'DRAFT' then
      perform erp.raise_err('ERP03','DOC_ITEMS_LOCKED','Return is locked');
    end if;
    if p_header ? 'check_refund_service' then
      if p_header <> jsonb_build_object('check_refund_service', true, 'updated_at', p_header->>'updated_at')
        or p_items <> '[]'::jsonb
        or v_return.settlement_method <> 'CASH_REFUND'
        or v_return.updated_at is distinct from v_version
      then
        perform erp.raise_err('ERP22','INVALID_STATE','Invalid refund service check');
      end if;
      return jsonb_build_object('id',v_return.id);
    end if;
    if v_payment is not null then
      if p_header <> jsonb_build_object('refund_payment_id', v_payment)
        or p_items <> '[]'::jsonb
        or v_return.settlement_method <> 'CASH_REFUND'
        or (v_return.refund_payment_id is not null and v_return.refund_payment_id <> v_payment)
      then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Invalid refund link');
      end if;
      select coalesce(sum(round(i.quantity * c.unit_cost,4)
        + round(coalesce(l.tax_amount,0) * i.quantity / l.quantity,4)),0)
        into v_total
        from public.purchase_return_items i
        join public.purchase_invoice_items l on l.id=i.purchase_invoice_item_id
        join public.v_purchase_items_costs c on c.id=l.id
        where i.purchase_return_id=v_return.id;
      if v_total <= 0 or not exists (
        select 1 from public.payment_allocations a
        join public.payments p on p.id=a.payment_id
        join public.payment_lines l on l.id=a.payment_line_id and l.payment_id=p.id
        join public.suppliers s on s.id=v_return.supplier_id
        where a.purchase_return_id=v_return.id and p.id=v_payment
          and p.status='POSTED' and p.payment_type='REFUND' and p.reversal_of_payment_id is null
          and l.line_type='SUPPLIER_REFUND' and l.direction='IN'
          and p.branch_id=v_return.branch_id and p.party_id=s.party_id
          and a.allocation_type='REFUND' and a.debt_currency_id=v_return.currency_id
        group by p.id having sum(a.settled_amount)=v_total
      ) then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Posted supplier refund allocation required');
      end if;
      if v_return.refund_payment_id is null then
        update public.purchase_returns set refund_payment_id=v_payment
          where id=v_return.id returning * into v_return;
      end if;
      return jsonb_build_object('id',v_return.id,'return_number',v_return.return_number,
        'updated_at',v_return.updated_at);
    end if;
    if v_return.refund_payment_id is not null or exists (
      select 1 from public.payment_allocations a join public.payments p on p.id=a.payment_id
      where a.purchase_return_id=v_return.id and a.allocation_type='REFUND'
        and p.status in ('DRAFT','POSTED')
    ) then
      perform erp.raise_err('ERP03','DOC_ITEMS_LOCKED','A refund voucher already exists');
    end if;
    if v_return.updated_at is distinct from v_version then
      perform erp.raise_err('ERP22','INVALID_STATE','PURCHASE_RETURN_VERSION_CONFLICT');
    end if;
  elsif v_request is null or v_payment is not null or v_version is not null or p_header ? 'check_refund_service' then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid return request identity');
  end if;

  select * into v_invoice from public.purchase_invoices where id=v_invoice_id;
  if not found or v_invoice.doc_status <> 'POSTED' then
    perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','A posted purchase invoice is required');
  end if;
  perform erp.require_branch(v_invoice.branch_id);
  perform erp.require_warehouse(v_warehouse_id);
  select * into v_warehouse from public.warehouses where id=v_warehouse_id and is_active;
  if not found or (v_warehouse.branch_id is not null and v_warehouse.branch_id <> v_invoice.branch_id) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Warehouse outside invoice branch');
  end if;

  if p_return_id is null then
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_request::text,61));
    select * into v_return from public.purchase_returns where draft_request_id=v_request;
    if found then
      perform erp.require_branch(v_return.branch_id);
      perform erp.require_warehouse(v_return.warehouse_id);
      if v_return.created_by is distinct from auth.uid() or v_return.status <> 'DRAFT' then
        perform erp.raise_err('ERP22','INVALID_STATE','PURCHASE_RETURN_VERSION_CONFLICT');
      end if;
      return jsonb_build_object('id',v_return.id,'return_number',v_return.return_number,
        'updated_at',v_return.updated_at);
    end if;
  end if;
  if v_date is null or v_reason is null or char_length(v_reason)>250
    or v_method is null or v_method not in ('SUPPLIER_CREDIT','CASH_REFUND')
    or jsonb_array_length(p_items)=0
    or exists (select 1 from jsonb_array_elements(p_items) i
      group by (i->>'purchase_invoice_item_id')::bigint having count(*)>1)
  then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid return header or duplicate lines');
  end if;
  for v_item in select value from jsonb_array_elements(p_items) loop
    select id, quantity into v_line from public.purchase_invoice_items
      where id=(v_item->>'purchase_invoice_item_id')::bigint and purchase_invoice_id=v_invoice.id;
    v_quantity := (v_item->>'quantity')::numeric;
    if not found or v_item - 'purchase_invoice_item_id' - 'quantity' <> '{}'::jsonb
      or v_quantity is null or v_quantity <= 0 or v_quantity <> round(v_quantity,4)
      or v_quantity::text in ('NaN','Infinity','-Infinity')
    then
      perform erp.raise_err('ERP22','INVALID_STATE','Invalid return line');
    end if;
    select coalesce(sum(i.quantity),0) into v_posted from public.purchase_return_items i
      join public.purchase_returns r on r.id=i.purchase_return_id
      where i.purchase_invoice_item_id=v_line.id and r.status='POSTED';
    if v_quantity > v_line.quantity - v_posted then
      perform erp.raise_err('ERP22','INVALID_STATE','Quantity exceeds returnable quantity');
    end if;
  end loop;
  if p_return_id is null then
    insert into public.purchase_returns(draft_request_id,purchase_invoice_id,supplier_id,
      branch_id,warehouse_id,currency_id,return_date,return_reason,settlement_method,notes)
    values(v_request,v_invoice.id,v_invoice.supplier_id,v_invoice.branch_id,v_warehouse_id,
      v_invoice.currency_id,v_date,v_reason,v_method,nullif(btrim(p_header->>'notes'),''))
    returning * into v_return;
  else
    if v_return.purchase_invoice_id <> v_invoice.id then
      perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Original invoice is fixed after creation');
    end if;
    update public.purchase_returns set warehouse_id=v_warehouse_id,return_date=v_date,
      return_reason=v_reason,settlement_method=v_method,notes=nullif(btrim(p_header->>'notes'),'')
      where id=v_return.id returning * into v_return;
    delete from public.purchase_return_items where purchase_return_id=v_return.id;
  end if;
  insert into public.purchase_return_items(purchase_return_id,purchase_invoice_item_id,
    variant_id,quantity,unit_cost,total_cost)
  select v_return.id,c.id,c.variant_id,(i->>'quantity')::numeric,c.unit_cost,
    round((i->>'quantity')::numeric*c.unit_cost,4)
  from jsonb_array_elements(p_items) i
  join public.v_purchase_items_costs c on c.id=(i->>'purchase_invoice_item_id')::bigint;
  return jsonb_build_object('id',v_return.id,'return_number',v_return.return_number,
    'updated_at',v_return.updated_at);
exception
  when invalid_text_representation or numeric_value_out_of_range
    or datetime_field_overflow or invalid_datetime_format or null_value_not_allowed then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid return data');
    return null;
end
$function$;

revoke all on function public.save_purchase_return_draft(bigint,jsonb,jsonb) from public, anon;
grant execute on function public.save_purchase_return_draft(bigint,jsonb,jsonb) to authenticated;
notify pgrst, 'reload schema';
