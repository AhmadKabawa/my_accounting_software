begin;
set local search_path=pg_catalog,public;
set local lock_timeout='4s';
do $baseline$
begin
  if to_regprocedure('public.search_inventory_picker_variants(bigint,text,bigint[],bigint,bigint,integer,boolean)') is not null
     or md5(pg_get_functiondef('erp.can_access_warehouse(bigint,boolean)'::regprocedure)) is distinct from '266d65f3d449e02198859a4c32ee58c0'
     or md5(pg_get_functiondef('erp.has_permission(text)'::regprocedure)) is distinct from '739601cac38b89485f7b549c0344fabc' then
    raise exception '127 inventory picker baseline changed';
  end if;
end $baseline$;

create function public.search_inventory_picker_variants(
  p_warehouse_id bigint, p_query text default null, p_favorite_variant_ids bigint[] default null,
  p_product_id bigint default null, p_after_id bigint default null,
  p_limit integer default 50, p_active_only boolean default false
)
returns table(id bigint,product_id bigint,product_name text,sku text,variant_name text,
              is_active boolean,product_color_id bigint,color_name text,size_id bigint,size_name text,unit_id bigint)
language plpgsql stable security invoker set search_path='' as $picker$
declare
  v_query text:=lower(coalesce(btrim(p_query),''));
begin
  if auth.uid() is null
     or not (
       (erp.has_permission('inventory.view') and erp.can_access_warehouse(p_warehouse_id,false))
       or ((erp.has_permission('inventory.transfer') or erp.has_permission('inventory.adjust'))
           and erp.can_access_warehouse(p_warehouse_id,true))
     )
     or not exists(select 1 from public.warehouses w where w.id=p_warehouse_id and w.is_active) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Inventory picker warehouse outside scope');
  end if;
  if p_limit is null or p_limit not between 1 and 100 or p_active_only is null
     or (p_after_id is not null and p_after_id<1) or (p_product_id is not null and p_product_id<1) then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid inventory picker page');
  end if;

  return query
    select v.id,v.product_id,p.name::text,v.sku::text,v.variant_name::text,v.is_active,
           v.product_color_id,c.name::text,v.size_id,s.name::text,v.unit_id
    from public.product_variants v
    join public.products p on p.id=v.product_id
    left join public.product_colors c on c.id=v.product_color_id
    left join public.sizes s on s.id=v.size_id
    where (p_product_id is null or v.product_id=p_product_id)
      and (p_after_id is null or v.id>p_after_id)
      and (p_favorite_variant_ids is null or v.id=any(p_favorite_variant_ids))
      and (not p_active_only or v.is_active)
      and (v_query='' or strpos(lower(v.sku),v_query)>0 or strpos(lower(p.name),v_query)>0
        or strpos(lower(coalesce(v.variant_name,'')),v_query)>0 or strpos(lower(coalesce(c.name,'')),v_query)>0
        or strpos(lower(coalesce(s.name,'')),v_query)>0
        or exists(select 1 from public.barcodes b where b.variant_id=v.id and b.is_active
          and strpos(lower(b.barcode),v_query)>0))
    order by v.id
    limit p_limit;
end $picker$;
revoke execute on function public.search_inventory_picker_variants(bigint,text,bigint[],bigint,bigint,integer,boolean)
  from public, anon, service_role;
grant execute on function public.search_inventory_picker_variants(bigint,text,bigint[],bigint,bigint,integer,boolean)
  to authenticated;
commit;
