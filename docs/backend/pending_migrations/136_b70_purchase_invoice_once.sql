-- Pending migration. Run as one transaction after reviewing the target ledger.
set local search_path = pg_catalog, public;
set local lock_timeout = '4s';
do $guard$
begin
  if current_user<>'postgres'
     or not exists (select 1 from supabase_migrations.schema_migrations
       where version='20261230191015' and name='131_pos_favorites_before_pagination')
     or exists (select 1 from supabase_migrations.schema_migrations
       where version>'20261230191015' and name not in ('132_portal_settings', '133_portal_catalog', '134_portal_carts', '135_portal_hardening'))
     or to_regclass('erp.invoice_creation_receipts') is not null
     or exists (select 1 from pg_proc where pronamespace in ('public'::regnamespace,'erp'::regnamespace)
       and proname in ('capture_invoice_creation','get_purchase_invoice_draft_receipt','create_purchase_invoice_draft_once'))
     or not exists (select 1 from pg_proc p where p.oid='public.save_purchase_invoice_draft(bigint,jsonb,jsonb)'::regprocedure
       and not p.prosecdef and md5(pg_get_functiondef(p.oid))='886fe758a3e48f85ddca5e144adf08eb'
       and has_function_privilege('authenticated',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE'))
     or (select count(*) from pg_class where oid in ('public.purchase_invoices'::regclass,'public.purchase_invoice_items'::regclass)
       and relrowsecurity)<>2
     or not exists (select 1 from pg_trigger where tgrelid='public.purchase_invoices'::regclass and tgname='trg_actor'
       and tgenabled='O' and tgfoid='erp.set_created_by()'::regprocedure
       and md5(pg_get_functiondef(tgfoid))='c9329d0a68d683ab2c27656d6d42b360')
     or md5(pg_get_functiondef('erp.can_access_branch(bigint,boolean)'::regprocedure))<>'bc694a87399cf14f640ed9c4044d66a0'
     or md5(pg_get_functiondef('erp.can_access_warehouse(bigint,boolean)'::regprocedure))<>'266d65f3d449e02198859a4c32ee58c0'
     or md5(pg_get_functiondef('erp.require_perm(text[])'::regprocedure))<>'8012ddd173b4f9bf775c63c91bf461ba' then
    raise exception 'B-70 invoice baseline changed';
  end if;
end $guard$;

create table erp.invoice_creation_receipts (
  actor_id uuid not null, request_id uuid not null,
  invoice_id bigint not null unique, invoice_uuid uuid not null,
  branch_id bigint not null, warehouses bigint[] not null,
  request_digest text not null,
  primary key (actor_id,request_id)
);
alter table erp.invoice_creation_receipts enable row level security;

-- A private capture trigger keeps receipt writes unavailable to clients.
-- Never use the local request envelope for authorization or row identity.
create function erp.capture_invoice_creation()
returns trigger language plpgsql security definer set search_path='' as $capture$
declare
  envelope jsonb := nullif(current_setting('erp.invoice_creation',true),'')::jsonb;
  ids bigint[];
begin
  if envelope is null then return new; end if;
  select array_agg(value::bigint) into ids from jsonb_array_elements_text(envelope->'warehouses');
  if auth.uid() is null or auth.uid() is distinct from new.created_by or new.doc_status<>'DRAFT'
     or not erp.can_access_branch(new.branch_id,true)
     or ids is null or exists(select 1 from unnest(ids) w where erp.can_access_warehouse(w,true) is not true) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Invoice creation outside operating scope');
  end if;
  perform erp.require_perm(array['purchasing.create','purchasing.post']);
  insert into erp.invoice_creation_receipts(actor_id,request_id,invoice_id,invoice_uuid,branch_id,warehouses,request_digest)
    values(auth.uid(),(envelope->>'key')::uuid,new.id,new.uuid,new.branch_id,ids,envelope->>'digest');
  return new;
end $capture$;
revoke execute on function erp.capture_invoice_creation() from public,anon,authenticated,service_role;
create trigger trg_b70_invoice_creation after insert on public.purchase_invoices
  for each row execute function erp.capture_invoice_creation();

create function public.get_purchase_invoice_draft_receipt(p_request_id uuid,p_header jsonb default null,p_items jsonb default null)
returns jsonb language plpgsql stable security definer set search_path='' as $receipt$
declare
  actor uuid := auth.uid();
  receipt erp.invoice_creation_receipts%rowtype;
  invoice public.purchase_invoices%rowtype;
begin
  if actor is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Authenticated invoice actor required'); end if;
  perform erp.require_perm(array['purchasing.create','purchasing.post']);
  if p_request_id is null or (p_header is null)<>(p_items is null) then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid invoice receipt input','INVOICE_REQUEST_INVALID');
  end if;
  select r.* into receipt from erp.invoice_creation_receipts r where r.actor_id=actor and r.request_id=p_request_id;
  if not found then return null; end if;
  if erp.can_access_branch(receipt.branch_id,true) is not true or exists (
      select 1 from unnest(receipt.warehouses) w where erp.can_access_warehouse(w,true) is not true) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Recorded invoice scope no longer available');
  end if;
  select i.* into invoice from public.purchase_invoices i
    where i.id=receipt.invoice_id and i.uuid=receipt.invoice_uuid and i.created_by=actor;
  if not found then
    perform erp.raise_err('ERP22','INVALID_STATE','Invoice receipt unavailable','INVOICE_REQUEST_UNAVAILABLE');
  end if;
  if erp.can_access_branch(invoice.branch_id,true) is not true or exists (
     select 1 from public.purchase_invoice_items l where l.purchase_invoice_id=invoice.id
       and erp.can_access_warehouse(l.warehouse_id,true) is not true) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Current invoice scope unavailable');
  end if;
  if p_header is not null and receipt.request_digest is distinct from
      encode(sha256(convert_to(jsonb_build_array(p_header,p_items)::text,'UTF8')),'hex') then
    perform erp.raise_err('ERP22','INVALID_STATE','Invoice creation payload changed','INVOICE_REQUEST_CONFLICT');
  end if;
  return jsonb_build_object('invoice_id',invoice.id,'status',invoice.doc_status,'replayed',true);
end $receipt$;

create function public.create_purchase_invoice_draft_once(p_request_id uuid,p_header jsonb,p_items jsonb)
returns jsonb language plpgsql security invoker set search_path='' as $create$
declare
  actor uuid := auth.uid();
  receipt jsonb;
  saved jsonb;
  ids bigint[];
  previous text := current_setting('erp.invoice_creation',true);
begin
  if actor is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Authenticated invoice actor required'); end if;
  perform erp.require_perm(array['purchasing.create','purchasing.post']);
  if p_request_id is null or jsonb_typeof(p_header) is distinct from 'object' or jsonb_typeof(p_items) is distinct from 'array' then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid invoice creation input','INVOICE_REQUEST_INVALID');
  end if;
  perform pg_advisory_xact_lock(hashtextextended(actor::text||':invoice-create:'||p_request_id::text,0));
  receipt:=public.get_purchase_invoice_draft_receipt(p_request_id,p_header,p_items);
  if receipt is not null then return receipt; end if;
  select array_agg(distinct (i->>'warehouse_id')::bigint) into ids from jsonb_array_elements(p_items) i;
  if ids is null or array_position(ids,null) is not null then
    perform erp.raise_err('ERP22','INVALID_STATE','Missing invoice warehouse','INVOICE_REQUEST_INVALID');
  end if;
  if exists(select 1 from unnest(ids) w where erp.can_access_warehouse(w,true) is not true) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Invoice warehouse outside operating scope');
  end if;
  perform set_config('erp.invoice_creation',jsonb_build_object('key',p_request_id,'warehouses',ids,
    'digest',encode(sha256(convert_to(jsonb_build_array(p_header,p_items)::text,'UTF8')),'hex'))::text,true);
  saved:=public.save_purchase_invoice_draft(null,p_header,p_items);
  perform set_config('erp.invoice_creation',coalesce(previous,''),true);
  receipt:=public.get_purchase_invoice_draft_receipt(p_request_id,p_header,p_items);
  if receipt is null or receipt->>'invoice_id' is distinct from saved->>'invoice_id' then
    raise exception 'B-70 invoice receipt capture failed';
  end if;
  return receipt||jsonb_build_object('replayed',false);
exception when invalid_text_representation or numeric_value_out_of_range then
  perform erp.raise_err('ERP22','INVALID_STATE','Invalid invoice input','INVOICE_REQUEST_INVALID');
end $create$;

revoke execute on function public.get_purchase_invoice_draft_receipt(uuid,jsonb,jsonb),
  public.create_purchase_invoice_draft_once(uuid,jsonb,jsonb) from public,anon,service_role;
grant execute on function public.get_purchase_invoice_draft_receipt(uuid,jsonb,jsonb),
  public.create_purchase_invoice_draft_once(uuid,jsonb,jsonb) to authenticated;
do $acl$
declare endpoint regprocedure;
begin
  if exists (select 1 from (values ('anon'),('authenticated'),('service_role')) r(role_name)
    where has_table_privilege(r.role_name,'erp.invoice_creation_receipts','SELECT,INSERT,UPDATE,DELETE,TRUNCATE,REFERENCES,TRIGGER')
       or has_any_column_privilege(r.role_name,'erp.invoice_creation_receipts','SELECT,INSERT,UPDATE,REFERENCES')
       or has_function_privilege(r.role_name,'erp.capture_invoice_creation()','EXECUTE')) then
    raise exception 'Unsafe B-70 invoice receipt grants';
  end if;
  foreach endpoint in array array['public.get_purchase_invoice_draft_receipt(uuid,jsonb,jsonb)'::regprocedure,
                                   'public.create_purchase_invoice_draft_once(uuid,jsonb,jsonb)'::regprocedure] loop
    if has_function_privilege('anon',endpoint,'EXECUTE') or has_function_privilege('service_role',endpoint,'EXECUTE')
       or not has_function_privilege('authenticated',endpoint,'EXECUTE') then
      raise exception 'Unsafe B-70 invoice RPC grants';
    end if;
  end loop;
end $acl$;

notify pgrst, 'reload schema';
