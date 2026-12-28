-- INV-02 — pending owner review. Never execute against production from CI.
begin;
create or replace function public.save_stock_transfer_draft(
  p_transfer_id bigint, p_header jsonb, p_items jsonb
) returns jsonb
language plpgsql security invoker set search_path to ''
as $function$
declare
  t public.stock_transfers;
  v_uuid uuid := (p_header->>'uuid')::uuid;
  v_from bigint := (p_header->>'from_warehouse_id')::bigint;
  v_to bigint := (p_header->>'to_warehouse_id')::bigint;
  v_version timestamptz := (p_header->>'updated_at')::timestamptz;
  v_notes text := nullif(btrim(p_header->>'notes'), '');
  v_item jsonb;
  v_variant bigint;
  v_requested numeric;
begin
  perform erp.require_perm(array['inventory.transfer']);
  if jsonb_typeof(p_header) is distinct from 'object'
     or jsonb_typeof(p_items) is distinct from 'array'
     or v_uuid is null or v_from is null or v_to is null or v_from = v_to then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid transfer draft');
  end if;
  perform erp.require_warehouse(v_from);
  if not erp.can_access_warehouse(v_to, false) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Destination warehouse inaccessible');
  end if;
  if (select count(*) from public.warehouses
      where id in (v_from,v_to) and is_active) <> 2 then
    perform erp.raise_err('ERP22','INVALID_STATE','Inactive or inaccessible warehouse');
  end if;

  -- Validate the complete replacement before changing any rows.
  if exists (select 1 from jsonb_array_elements(p_items) j
      group by (j->>'variant_id')::bigint having count(*) > 1) then
    perform erp.raise_err('ERP22','INVALID_STATE','Duplicate variant');
  end if;
  for v_item in select value from jsonb_array_elements(p_items) loop
    v_variant := (v_item->>'variant_id')::bigint;
    v_requested := (v_item->>'quantity_requested')::numeric;
    if v_variant is null or v_requested is null or v_requested <= 0
       or v_requested <> round(v_requested,4)
       or v_requested::text in ('NaN','Infinity','-Infinity') then
      perform erp.raise_err('ERP22','INVALID_STATE','Invalid requested quantity');
    end if;
  end loop;

  -- A client-generated UUID identifies a lost creation response. Do not silently
  -- replace a previously committed draft when an old creation is replayed.
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_uuid::text,0));
  if p_transfer_id is null then
    if v_version is not null or exists(select 1 from public.stock_transfers where uuid=v_uuid) then
      perform erp.raise_err('ERP22','INVALID_STATE','TRANSFER_VERSION_CONFLICT');
    end if;
    insert into public.stock_transfers(uuid,from_warehouse_id,to_warehouse_id,requested_at,notes)
      values(v_uuid,v_from,v_to,now(),v_notes)
      returning * into t;
  else
    select * into t from public.stock_transfers where id=p_transfer_id for update;
    if not found then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','Transfer inaccessible');
    end if;
    perform erp.require_warehouse(t.from_warehouse_id);
    if t.status <> 'DRAFT' then
      perform erp.raise_err('ERP01','DOC_LOCKED','Transfer is locked');
    end if;
    if t.uuid is distinct from v_uuid or t.updated_at is distinct from v_version then
      perform erp.raise_err('ERP22','INVALID_STATE','TRANSFER_VERSION_CONFLICT');
    end if;
    update public.stock_transfers
      set from_warehouse_id=v_from,to_warehouse_id=v_to,notes=v_notes
      where id=t.id returning * into t;
  end if;
  delete from public.stock_transfer_items where stock_transfer_id=t.id
    and not exists(select 1 from jsonb_array_elements(p_items) j
      where (j->>'variant_id')::bigint=variant_id);
  for v_item in select value from jsonb_array_elements(p_items)
      order by (value->>'variant_id')::bigint loop
    insert into public.stock_transfer_items(stock_transfer_id,variant_id,quantity_requested)
      values(t.id,(v_item->>'variant_id')::bigint,(v_item->>'quantity_requested')::numeric)
      on conflict(stock_transfer_id,variant_id) do update
        set quantity_requested=excluded.quantity_requested;
  end loop;
  return jsonb_build_object('id',t.id,'uuid',t.uuid,
    'transfer_number',t.transfer_number,'updated_at',t.updated_at);
end $function$;
revoke all on function public.save_stock_transfer_draft(bigint,jsonb,jsonb) from public, anon;
grant execute on function public.save_stock_transfer_draft(bigint,jsonb,jsonb) to authenticated;
commit;
