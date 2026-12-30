-- CAT-10 reads inventory as product groups and discloses the authorized children.
begin;

create function public.get_inventory_product_balances(p_query jsonb default '{}'::jsonb)
returns jsonb language plpgsql stable security invoker set search_path to ''
as $$
declare
  v_mode text := coalesce(p_query->>'mode', 'products');
  v_warehouses bigint[];
  v_product bigint := (p_query->>'product_id')::bigint;
  v_variant bigint := (p_query->>'variant_id')::bigint;
  v_unit bigint := (p_query->>'unit_id')::bigint;
  v_damaged boolean := coalesce((p_query->>'damaged')::boolean, false);
  v_search text := lower(trim(coalesce(p_query->>'search', '')));
  v_sort text := coalesce(p_query->>'sort', 'name');
  v_ascending boolean := coalesce((p_query->>'ascending')::boolean, true);
  v_limit int := least(greatest(coalesce((p_query->>'limit')::int, 25), 1), 100);
  v_offset int := greatest(coalesce((p_query->>'offset')::int, 0), 0);
  v_result jsonb;
begin
  if auth.uid() is null or erp.has_permission('inventory.view') is not true then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Product balances require inventory.view');
  end if;
  if v_mode not in ('products', 'variants') or (v_mode = 'variants' and v_product is null)
    or v_sort not in ('name', 'variant_count', 'quantity')
    or (v_sort = 'quantity' and v_unit is null) then
    raise exception using errcode = '22023', message = 'Invalid product balance mode or sort';
  end if;
  if nullif(p_query->'warehouse_ids', 'null'::jsonb) is not null then
    select coalesce(array_agg(id::bigint), '{}'::bigint[]) into v_warehouses
      from jsonb_array_elements_text(p_query->'warehouse_ids') as ids(id);
  end if;

  with scoped as materialized (
    select b.product_id, b.product_name, b.variant_id, b.variant_name, b.sku,
      b.warehouse_id, b.warehouse_name, v.unit_id, u.name as unit_name,
      v.product_color_id, v.size_id, b.quantity_on_hand, b.quantity_reserved,
      b.quantity_available, b.min_quantity
    from public.v_stock_available b
    join public.product_variants v on v.id=b.variant_id
    left join public.units u on u.id=v.unit_id
    where erp.can_access_warehouse(b.warehouse_id)
      and (v_warehouses is null or b.warehouse_id=any(v_warehouses))
      and (v_product is null or b.product_id=v_product)
      and (v_variant is null or b.variant_id=v_variant)
      and (v_unit is null or v.unit_id=v_unit)
      and (not v_damaged or exists (
        select 1 from public.warehouses w
        where w.id=b.warehouse_id and w.warehouse_type='DAMAGED'
      ))
  ),
  candidates as (
    select product_id, product_name, count(distinct variant_id) as variant_count,
      count(distinct warehouse_id) as warehouse_count,
      count(*) as balance_count,
      sum(quantity_available) filter (where v_unit is not null) as available_for_sort
    from scoped
    where v_mode='products'
    group by product_id, product_name
    having v_search='' or bool_or(
      strpos(lower(product_name),v_search)>0 or strpos(lower(coalesce(variant_name,'')),v_search)>0
      or strpos(lower(sku),v_search)>0
    )
  ),
  numbered_products as (
    select p.*, row_number() over (
      order by
        case when v_sort='name' and v_ascending then lower(product_name) end,
        case when v_sort='name' and not v_ascending then lower(product_name) end desc,
        case when v_sort='variant_count' and v_ascending then variant_count end,
        case when v_sort='variant_count' and not v_ascending then variant_count end desc,
        case when v_sort='quantity' and v_ascending then available_for_sort end,
        case when v_sort='quantity' and not v_ascending then available_for_sort end desc,
        product_id
    ) as position
    from candidates p
  ),
  product_page as (
    select * from numbered_products order by position limit v_limit offset v_offset
  ),
  unit_totals as (
    select b.product_id, b.unit_id, b.unit_name,
      case when b.unit_id is null then b.variant_id end as unknown_unit_variant_id,
      sum(b.quantity_on_hand)::text as quantity_on_hand,
      sum(b.quantity_reserved)::text as quantity_reserved,
      sum(b.quantity_available)::text as quantity_available
    from scoped b
    join product_page p on p.product_id=b.product_id
    group by b.product_id, b.unit_id, b.unit_name,
      case when b.unit_id is null then b.variant_id end
  ),
  metrics as (
    select product_id, jsonb_agg(to_jsonb(t)-'product_id'
      order by unit_id nulls last, unknown_unit_variant_id) as quantities
    from unit_totals t
    group by product_id
  ),
  variant_page as (
    select b.* from scoped b where v_mode='variants'
    order by b.variant_id, b.warehouse_id limit v_limit offset v_offset
  )
  select case when v_mode='products' then jsonb_build_object(
    'count',(select count(*) from candidates),
    'rows',coalesce((
      select jsonb_agg(
        (to_jsonb(p)-'position'-'available_for_sort') || jsonb_build_object('quantities', m.quantities)
        order by p.position)
      from product_page p join metrics m on m.product_id=p.product_id
    ),'[]'::jsonb)
  ) else jsonb_build_object(
    'count',(select count(*) from scoped),
    'rows',coalesce((
      select jsonb_agg(jsonb_build_object(
        'warehouse_id',b.warehouse_id,'warehouse_name',b.warehouse_name,
        'product_id',b.product_id,'product_name',b.product_name,'variant_id',b.variant_id,
        'variant_name',b.variant_name,'sku',b.sku,'unit_id',b.unit_id,'unit_name',b.unit_name,
        'color_name',c.name,'size_name',s.name,
        'quantity_on_hand',b.quantity_on_hand::text,'quantity_available',b.quantity_available::text,
        'quantity_reserved',b.quantity_reserved::text,'min_quantity',b.min_quantity::text
      ) order by b.variant_id,b.warehouse_id)
      from variant_page b
      left join public.product_colors c on c.id=b.product_color_id
      left join public.sizes s on s.id=b.size_id
    ),'[]'::jsonb)
  ) end into v_result;

  return v_result;
end
$$;

revoke all on function public.get_inventory_product_balances(jsonb) from public, anon, authenticated;
grant execute on function public.get_inventory_product_balances(jsonb) to authenticated;
notify pgrst, 'reload schema';
commit;
