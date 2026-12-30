begin;
set local lock_timeout='3s'; set local search_path=public;
create table public.product_reorder_defaults(
  product_id bigint not null references public.products(id) on delete cascade,
  warehouse_id bigint not null references public.warehouses(id),
  unit_id bigint references public.units(id),
  min_quantity numeric(20,4) not null check (min_quantity>=0),
  reorder_quantity numeric(20,4) check (reorder_quantity>=0),
  updated_at timestamptz not null default now(),
  primary key (product_id,warehouse_id));
alter table public.product_reorder_defaults enable row level security;
revoke all on public.product_reorder_defaults from public, anon, authenticated;
grant select on public.product_reorder_defaults to authenticated, service_role;
create policy p_read on public.product_reorder_defaults for select to authenticated using
  (erp.has_any_permission('{inventory.view,accounting.view,reports.view}'::text[]) and erp.can_access_warehouse(warehouse_id));

create table erp.product_reorder_revisions(product_id bigint not null, warehouse_id bigint not null, revision bigint not null, primary key(product_id,warehouse_id));
create table erp.reorder_policy_requests(actor uuid not null, request_id uuid not null, request jsonb not null, response jsonb not null, primary key(actor,request_id));
alter table erp.product_reorder_revisions enable row level security;
alter table erp.reorder_policy_requests enable row level security;
revoke all on erp.product_reorder_revisions, erp.reorder_policy_requests from public, anon, authenticated;

create function erp.bump_reorder_revision() returns trigger language plpgsql security definer set search_path to '' as $$
declare j jsonb; v_product bigint;
begin
  for j in select x from unnest(array[case when tg_op<>'INSERT' then to_jsonb(old) end, case when tg_op<>'DELETE' then to_jsonb(new) end]) x where x is not null loop
    v_product := coalesce((j->>'product_id')::bigint,(select v.product_id from public.product_variants v where v.id=(j->>'variant_id')::bigint));
    if v_product is not null then
      insert into erp.product_reorder_revisions as r values(v_product,(j->>'warehouse_id')::bigint,1)
        on conflict (product_id,warehouse_id) do update set revision=r.revision+1;
    end if;
  end loop;
  return null;
end $$;
revoke all on function erp.bump_reorder_revision() from public, anon, authenticated;
create trigger trg_reorder_revision after insert or update or delete on public.product_reorder_defaults for each row execute function erp.bump_reorder_revision();
create trigger trg_reorder_revision after insert or update or delete on public.variant_reorder_levels for each row execute function erp.bump_reorder_revision();

-- Direct exception writes (existing screen) now also require operating access to the warehouse.
create policy p_scope_insert on public.variant_reorder_levels as restrictive for insert to authenticated with check (erp.can_access_warehouse(warehouse_id,true));
create policy p_scope_update on public.variant_reorder_levels as restrictive for update to authenticated using (erp.can_access_warehouse(warehouse_id,true)) with check (erp.can_access_warehouse(warehouse_id,true));
create policy p_scope_delete on public.variant_reorder_levels as restrictive for delete to authenticated using (erp.can_access_warehouse(warehouse_id,true));

create view public.v_effective_reorder_levels with (security_invoker=true) as
  select r.variant_id, r.warehouse_id, r.min_quantity, r.reorder_quantity, 'override'::text as source from public.variant_reorder_levels r
  union all
  select v.id, d.warehouse_id, d.min_quantity, d.reorder_quantity, 'default'::text
  from public.product_reorder_defaults d
  join public.product_variants v on v.product_id=d.product_id and v.unit_id is not distinct from d.unit_id
  where not exists (select 1 from public.variant_reorder_levels r where r.variant_id=v.id and r.warehouse_id=d.warehouse_id);
revoke all on public.v_effective_reorder_levels from public, anon, authenticated;
grant select on public.v_effective_reorder_levels to authenticated, service_role;

do $migration$
declare n text; d text;
begin
  foreach n in array array['v_stock_available','v_reorder_levels'] loop
    d:=pg_get_viewdef(('public.'||n)::regclass);
    if length(d)-length(replace(d,'JOIN variant_reorder_levels r ',''))<>length('JOIN variant_reorder_levels r ') then raise exception 'Unexpected view %',n; end if;
    execute format('create or replace view public.%I with (security_invoker=true) as %s', n, replace(d,'JOIN variant_reorder_levels r ','JOIN v_effective_reorder_levels r '));
  end loop;
end $migration$;

create function erp.reorder_quantity_value(p jsonb) returns numeric language plpgsql immutable set search_path to '' as $$
begin
  if p is null or p='null'::jsonb then return null; end if;
  if jsonb_typeof(p)<>'string' or (p#>>'{}') !~ '^[0-9]{1,16}([.][0-9]{1,4})?$' then
    perform erp.raise_err('ERP22','REORDER_INVALID_QUANTITY','Quantities are decimal strings with up to four decimals'); end if;
  return (p#>>'{}')::numeric;
end $$;

create function erp.reorder_snapshot(p_product bigint, p_warehouses bigint[]) returns jsonb language sql stable security definer set search_path to '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('warehouse_id',w.id,'variant_id',v.id,
    'min_quantity',e.min_quantity::text,'reorder_quantity',e.reorder_quantity::text,
    'source',coalesce(e.source,case when d.product_id is not null then 'unit_mismatch' else 'none' end)) order by w.id,v.id),'[]'::jsonb)
  from unnest(p_warehouses) w(id)
  join public.product_variants v on v.product_id=p_product
  left join public.v_effective_reorder_levels e on e.variant_id=v.id and e.warehouse_id=w.id
  left join public.product_reorder_defaults d on d.product_id=p_product and d.warehouse_id=w.id
$$;
revoke all on function erp.reorder_quantity_value(jsonb), erp.reorder_snapshot(bigint,bigint[]) from public, anon, authenticated;

create function public.get_product_reorder_policy(p_query jsonb) returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare v_product bigint:=(p_query->>'product_id')::bigint; v_wh bigint:=(p_query->>'warehouse_id')::bigint; v_policy jsonb; v_units int; v_unit bigint;
begin
  if auth.uid() is null or not erp.has_permission('inventory.view') then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Reorder policy requires inventory.view'); end if;
  if not exists(select 1 from public.products where id=v_product) then
    perform erp.raise_err('ERP18','REORDER_PRODUCT_NOT_FOUND','Product not found'); end if;
  if v_wh is not null and not erp.can_access_warehouse(v_wh) then
    perform erp.raise_err('ERP16','REORDER_WAREHOUSE_DENIED','Warehouse is outside your scope'); end if;
  select count(distinct coalesce(unit_id,0)), min(unit_id) into v_units, v_unit from public.product_variants where product_id=v_product and is_active;
  if v_wh is not null then
    select jsonb_build_object('warehouse_id',v_wh,
      'revision',coalesce((select revision from erp.product_reorder_revisions where product_id=v_product and warehouse_id=v_wh),0),
      'default',(select jsonb_build_object('min_quantity',min_quantity::text,'reorder_quantity',reorder_quantity::text,'unit_id',unit_id)
        from public.product_reorder_defaults where product_id=v_product and warehouse_id=v_wh),
      'variants',coalesce((select jsonb_agg(s||jsonb_build_object('sku',v.sku,'variant_name',v.variant_name,'color_name',c.name,'size_name',z.name,
          'unit_id',v.unit_id,'unit_name',u.name,'is_active',v.is_active) order by v.id)
        from jsonb_array_elements(erp.reorder_snapshot(v_product,array[v_wh])) s
        join public.product_variants v on v.id=(s->>'variant_id')::bigint
        left join public.product_colors c on c.id=v.product_color_id
        left join public.sizes z on z.id=v.size_id
        left join public.units u on u.id=v.unit_id),'[]'::jsonb)) into v_policy;
  end if;
  return jsonb_build_object('version',1,'product_id',v_product,'mixed_units',v_units>1,'unit_id',case when v_units=1 then v_unit end,
    'warehouses',coalesce((select jsonb_agg(jsonb_build_object('id',w.id,'name',w.name,'warehouse_type',w.warehouse_type,
        'can_write',erp.has_permission('catalog.manage') and erp.can_access_warehouse(w.id,true),
        'has_default',d.product_id is not null,'revision',coalesce(r.revision,0)) order by w.id)
      from public.warehouses w
      left join public.product_reorder_defaults d on d.warehouse_id=w.id and d.product_id=v_product
      left join erp.product_reorder_revisions r on r.warehouse_id=w.id and r.product_id=v_product
      where w.is_active and erp.can_access_warehouse(w.id)),'[]'::jsonb),
    'policy',v_policy);
end $$;

create function public.save_product_reorder_policy(p_request jsonb) returns jsonb language plpgsql security definer set search_path to '' as $$
declare
  v_actor uuid:=auth.uid(); v_req uuid; v_product bigint; v_all boolean; v_ids bigint[]; v_allowed bigint[]; v_stored jsonb; v_response jsonb;
  v_default jsonb; v_over jsonb; o jsonb; w record; v_min numeric; v_reorder numeric; v_variant bigint; v_units int; v_unit bigint;
  v_before jsonb; v_after jsonb; v_skipped jsonb:='[]';
begin
  if v_actor is null or not erp.has_permission('inventory.view') or not erp.has_permission('catalog.manage') then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Reorder changes require inventory.view and catalog.manage'); end if;
  if jsonb_typeof(p_request) is distinct from 'object'
    or p_request-array['request_id','product_id','apply_to_all','warehouses','default','overrides']<>'{}'::jsonb
    or jsonb_typeof(p_request->'warehouses') is distinct from 'array' or p_request->>'request_id' is null or p_request->>'product_id' is null
    or (p_request ? 'overrides' and jsonb_typeof(p_request->'overrides')<>'array')
    or (p_request ? 'default' and jsonb_typeof(p_request->'default') not in ('object','null'))
    or not (p_request ? 'default' or coalesce(p_request->'overrides','[]')<>'[]'::jsonb) then
    perform erp.raise_err('ERP22','REORDER_INVALID_REQUEST','Invalid reorder request'); end if;
  v_req:=(p_request->>'request_id')::uuid; v_product:=(p_request->>'product_id')::bigint;
  v_all:=coalesce((p_request->>'apply_to_all')::boolean,false); v_over:=coalesce(p_request->'overrides','[]'); v_default:=p_request->'default';
  select array_agg((x->>'warehouse_id')::bigint order by (x->>'warehouse_id')::bigint) into v_ids from jsonb_array_elements(p_request->'warehouses') x;
  if v_ids is null or array_position(v_ids,null) is not null or cardinality(v_ids)<>(select count(distinct i) from unnest(v_ids) i) then
    perform erp.raise_err('ERP22','REORDER_INVALID_REQUEST','Warehouses must be listed once'); end if;
  if exists(select 1 from unnest(v_ids) i where not coalesce(erp.can_access_warehouse(i,true),false)
      or not exists(select 1 from public.warehouses x where x.id=i and x.is_active)) then
    perform erp.raise_err('ERP16','REORDER_WAREHOUSE_DENIED','Operating access is required on every target warehouse'); end if;
  perform pg_advisory_xact_lock(hashtextextended(v_actor::text||v_req::text,117));
  select q.request,q.response into v_stored,v_response from erp.reorder_policy_requests q where q.actor=v_actor and q.request_id=v_req;
  if found then
    if v_stored<>p_request then perform erp.raise_err('ERP22','REQUEST_ID_REUSED','Request UUID has already been used with another payload'); end if;
    return v_response;
  end if;
  if (v_all and (v_default is null or jsonb_typeof(v_default)<>'object' and v_default<>'null'::jsonb or v_over<>'[]'::jsonb))
     or (not v_all and cardinality(v_ids)<>1) then
    perform erp.raise_err('ERP22','REORDER_INVALID_REQUEST','Apply to all takes a default only; otherwise send one warehouse'); end if;
  perform pg_advisory_xact_lock(hashtextextended('reorder:'||v_product,117));
  if v_all then
    select coalesce(array_agg(x.id order by x.id) filter (where x.warehouse_type<>'DAMAGED'),'{}'),
      coalesce(jsonb_agg(jsonb_build_object('warehouse_id',x.id,'reason','DAMAGED') order by x.id) filter (where x.warehouse_type='DAMAGED'),'[]')
      into v_allowed, v_skipped from public.warehouses x where x.is_active and erp.can_access_warehouse(x.id,true);
    if v_allowed<>v_ids then perform erp.raise_err('ERP22','REORDER_SCOPE_CHANGED','Confirm the current warehouse set',array_to_string(v_allowed,',')); end if;
  end if;
  perform 1 from public.products where id=v_product for share;
  if not found then perform erp.raise_err('ERP18','REORDER_PRODUCT_NOT_FOUND','Product not found'); end if;
  perform 1 from public.product_variants where product_id=v_product for share;
  insert into erp.product_reorder_revisions select v_product,i,0 from unnest(v_ids) i on conflict do nothing;
  for w in select r.warehouse_id,r.revision from erp.product_reorder_revisions r where r.product_id=v_product and r.warehouse_id=any(v_ids) order by r.warehouse_id for update loop
    if w.revision is distinct from (select (x->>'expected_revision')::bigint from jsonb_array_elements(p_request->'warehouses') x where (x->>'warehouse_id')::bigint=w.warehouse_id) then
      perform erp.raise_err('ERP22','REORDER_REVISION_CONFLICT','The policy changed; reload it',format('warehouse_id=%s;revision=%s',w.warehouse_id,w.revision)); end if;
  end loop;
  v_before:=erp.reorder_snapshot(v_product,v_ids);

  if v_default='null'::jsonb then
    delete from public.product_reorder_defaults where product_id=v_product and warehouse_id=any(v_ids);
  elsif v_default is not null then
    if v_default-array['min_quantity','reorder_quantity','unit_id']<>'{}'::jsonb or not v_default ? 'unit_id' then
      perform erp.raise_err('ERP22','REORDER_INVALID_REQUEST','Default needs min_quantity, reorder_quantity and unit_id'); end if;
    v_min:=erp.reorder_quantity_value(v_default->'min_quantity'); v_reorder:=erp.reorder_quantity_value(v_default->'reorder_quantity');
    if v_min is null then perform erp.raise_err('ERP22','REORDER_INVALID_QUANTITY','Minimum is required'); end if;
    select count(distinct coalesce(unit_id,0)), min(unit_id) into v_units, v_unit from public.product_variants where product_id=v_product and is_active;
    if v_units>1 then perform erp.raise_err('ERP22','REORDER_MIXED_UNITS','Variants use different units; set exceptions per variant'); end if;
    if v_units=1 and v_unit is distinct from (v_default->>'unit_id')::bigint then
      perform erp.raise_err('ERP22','REORDER_UNIT_MISMATCH','Unit differs from the variants unit'); end if;
    insert into public.product_reorder_defaults(product_id,warehouse_id,unit_id,min_quantity,reorder_quantity)
      select v_product,i,(v_default->>'unit_id')::bigint,v_min,v_reorder from unnest(v_ids) i
      on conflict (product_id,warehouse_id) do update set unit_id=excluded.unit_id,min_quantity=excluded.min_quantity,
        reorder_quantity=excluded.reorder_quantity,updated_at=now();
  end if;

  if (select count(*)<>count(distinct x->>'variant_id') from jsonb_array_elements(v_over) x) then
    perform erp.raise_err('ERP22','REORDER_INVALID_REQUEST','Each variant must appear once'); end if;
  for o in select value from jsonb_array_elements(v_over) loop
    v_variant:=(o->>'variant_id')::bigint;
    if not exists(select 1 from public.product_variants where id=v_variant and product_id=v_product) then
      perform erp.raise_err('ERP18','REORDER_VARIANT_MISMATCH','Variant does not belong to the product'); end if;
    if o=jsonb_build_object('variant_id',o->'variant_id','remove',true) then
      delete from public.variant_reorder_levels where variant_id=v_variant and warehouse_id=v_ids[1];
    else
      if o-array['variant_id','min_quantity','reorder_quantity']<>'{}'::jsonb then
        perform erp.raise_err('ERP22','REORDER_INVALID_REQUEST','Invalid override'); end if;
      v_min:=erp.reorder_quantity_value(o->'min_quantity'); v_reorder:=erp.reorder_quantity_value(o->'reorder_quantity');
      if v_min is null then perform erp.raise_err('ERP22','REORDER_INVALID_QUANTITY','Minimum is required'); end if;
      insert into public.variant_reorder_levels(variant_id,warehouse_id,min_quantity,reorder_quantity) values(v_variant,v_ids[1],v_min,v_reorder)
        on conflict (variant_id,warehouse_id) do update set min_quantity=excluded.min_quantity,reorder_quantity=excluded.reorder_quantity;
    end if;
  end loop;

  v_after:=erp.reorder_snapshot(v_product,v_ids);
  with diff as (
    select (a->>'warehouse_id')::bigint wid,(a->>'variant_id')::bigint vid
    from jsonb_array_elements(v_after) a join jsonb_array_elements(v_before) b
      on a->>'warehouse_id'=b->>'warehouse_id' and a->>'variant_id'=b->>'variant_id'
    where a->'min_quantity' is distinct from b->'min_quantity' or a->'reorder_quantity' is distinct from b->'reorder_quantity'
  )
  select jsonb_build_object('version',1,'product_id',v_product,'warehouse_count',cardinality(v_ids),
    'affected_warehouse_count',count(distinct wid),'affected_variant_count',count(distinct vid),
    'preserved_override_count',(select count(*) from jsonb_array_elements(v_after) a where a->>'source'='override'
        and not exists(select 1 from jsonb_array_elements(v_over) x where x->>'variant_id'=a->>'variant_id')),
    'unit_mismatch_variant_count',(select count(distinct a->>'variant_id') from jsonb_array_elements(v_after) a where a->>'source'='unit_mismatch'),
    'skipped',v_skipped,
    'warehouses',(select jsonb_agg(jsonb_build_object('warehouse_id',r.warehouse_id,'revision',r.revision,
        'default',(select jsonb_build_object('min_quantity',d.min_quantity::text,'reorder_quantity',d.reorder_quantity::text,'unit_id',d.unit_id)
          from public.product_reorder_defaults d where d.product_id=v_product and d.warehouse_id=r.warehouse_id),
        'variants',(select coalesce(jsonb_agg(a-'warehouse_id'),'[]') from jsonb_array_elements(v_after) a where (a->>'warehouse_id')::bigint=r.warehouse_id)
      ) order by r.warehouse_id) from erp.product_reorder_revisions r where r.product_id=v_product and r.warehouse_id=any(v_ids)))
    into v_response from diff;
  insert into erp.reorder_policy_requests values(v_actor,v_req,p_request,v_response);
  return v_response;
end $$;
revoke all on function public.get_product_reorder_policy(jsonb), public.save_product_reorder_policy(jsonb) from public, anon, authenticated;
grant execute on function public.get_product_reorder_policy(jsonb), public.save_product_reorder_policy(jsonb) to authenticated;
notify pgrst, 'reload schema';
commit;
