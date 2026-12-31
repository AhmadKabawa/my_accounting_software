-- Forward only, requires CAT-10 117. No alteration to source views or grants.
create function public.get_inventory_dashboard(p_query jsonb)
returns jsonb language plpgsql stable security invoker set search_path = pg_catalog, public
as $$
declare
  branch bigint := (p_query->>'branch_id')::bigint;
  ids bigint[];
  section text := p_query->>'section';
  metric text := p_query->>'metric';
  start_at timestamptz := (p_query->>'from')::timestamptz;
  stop_at timestamptz := (p_query->>'until')::timestamptz;
  take_n integer := least(50,greatest(1,coalesce((p_query->>'limit')::int,6)));
  skip_n integer := greatest(0,(p_query->>'offset')::int);
  result jsonb;
begin
  if auth.uid() is null or erp.has_permission('inventory.view') is not true
     or branch is null or erp.can_access_branch(branch) is not true then
    raise insufficient_privilege;
  end if;
  select array_agg(distinct id::bigint order by id::bigint) into ids
  from jsonb_array_elements_text(p_query->'warehouse_ids') x(id);
  if ids is null or cardinality(ids) <> (
    select count(*) from public.warehouses w where w.id=any(ids)
    and w.is_active and erp.can_access_warehouse(w.id)
    and case when w.branch_id is null or w.warehouse_type='CENTRAL'
      then cardinality(ids)=1 and erp.has_permission('warehouse.central.access')
      else w.branch_id=branch end
  ) then raise insufficient_privilege; end if;
  if section='activity' then
    if start_at is null or stop_at is null or stop_at<=start_at
       or stop_at-start_at>interval '31 days' then raise invalid_parameter_value; end if;
    select jsonb_build_object('rows',coalesce(jsonb_agg(to_jsonb(r) order by r.movement_date desc,r.id desc),'[]')) into result
    from (
      select m.id,m.warehouse_id,m.variant_id,m.direction,m.quantity::text,m.reference_type,
        m.reference_id,m.movement_date,v.variant_name,v.sku,v.unit_id,u.name unit_name,p.name product_name,m.movement_type
      from public.stock_movements m
      join public.product_variants v on v.id=m.variant_id
      join public.products p on p.id=v.product_id left join public.units u on u.id=v.unit_id
      where m.warehouse_id=any(ids) and m.movement_date>=start_at and m.movement_date<stop_at
      order by m.movement_date desc,m.id desc limit take_n
    ) r;
  elsif section='drafts' then
    select jsonb_build_object('rows',coalesce(jsonb_agg(to_jsonb(r) order by r.adjustment_date,r.id),'[]')) into result
    from (select id,warehouse_id,adjustment_number,adjustment_date,status from public.stock_adjustments
      where warehouse_id=any(ids) and status='DRAFT' order by adjustment_date,id limit take_n) r;
  elsif section='transfers' then
    if metric is not null and metric not in ('incoming','outgoing','transit') then raise invalid_parameter_value; end if;
    with docs as materialized (
      select t.id,t.transfer_number,t.status,a.name origin,b.name destination,
        t.from_warehouse_id src,t.to_warehouse_id dst,coalesce(t.shipped_at,t.approved_at,t.requested_at) event_at
      from public.stock_transfers t
      join public.warehouses a on t.from_warehouse_id=a.id
      join public.warehouses b on t.to_warehouse_id=b.id
      where (a.id=any(ids) or b.id=any(ids)) and erp.can_access_warehouse(a.id)
        and erp.can_access_warehouse(b.id)
        and (erp.has_permission('warehouse.central.access') or
          (a.branch_id is not null and b.branch_id is not null and a.warehouse_type<>'CENTRAL' and b.warehouse_type<>'CENTRAL'))
        and t.status in ('DRAFT','APPROVED','IN_TRANSIT')
    ), filtered as (
      select * from docs where metric is null or (status='IN_TRANSIT' and
        case metric when 'incoming' then dst=any(ids) when 'outgoing' then src=any(ids) else true end)
    )
    select jsonb_build_object('transit',(select count(*) from docs where status='IN_TRANSIT'),
      'total',(select count(*) from filtered),
      'sites',(select jsonb_agg(jsonb_build_object('warehouse_id',w,
        'incoming',(select count(*) from docs where dst=w and status='IN_TRANSIT'),
        'outgoing',(select count(*) from docs where src=w and status='IN_TRANSIT'))) from unnest(ids) w),
      'rows',coalesce((select jsonb_agg(to_jsonb(r) order by event_at,id) from
        (select * from filtered order by event_at,id limit take_n offset skip_n) r),'[]')) into result;
  elsif section='stock' then
    if metric is not null and metric not in ('available','depleted','damaged','low') then raise invalid_parameter_value; end if;
    with sites as materialized (
      select id,warehouse_type,is_sellable from public.warehouses where id=any(ids)
    ), evidence as (
      select b.warehouse_id,b.product_id,b.product_name,b.quantity_available>0 positive,
        b.quantity_on_hand>0 physical,true has_balance
      from public.v_stock_available b join sites s on s.id=b.warehouse_id
      union all
      select e.warehouse_id,v.product_id,p.name,false,false,false
      from public.v_effective_reorder_levels e join sites s on s.id=e.warehouse_id
      join public.product_variants v on v.id=e.variant_id join public.products p on p.id=v.product_id
    ), products as materialized (
      select warehouse_id,product_id,product_name,
        bool_or(positive and is_sellable and warehouse_type<>'DAMAGED') available,
        bool_or(is_sellable and warehouse_type<>'DAMAGED') ranged,
        bool_or(physical and warehouse_type='DAMAGED') damaged,bool_or(has_balance) stocked
      from evidence join sites on warehouse_id=sites.id group by warehouse_id,product_id,product_name
    ), totals as (
      select product_id,product_name,bool_or(available) available,bool_or(damaged) damaged,
        bool_or(ranged) and not bool_or(available) depleted
      from products group by product_id,product_name
    ), shortages as materialized (
      select l.product_id,l.product_name,l.variant_id,l.variant_name,l.sku,l.warehouse_id,
        l.min_quantity::text,l.quantity_available::text,v.unit_id,u.name unit_name,
        case when l.min_quantity>0 then l.shortage/l.min_quantity
          when l.quantity_available<0 then 1 else 0 end severity
      from public.v_reorder_levels l join sites s on s.id=l.warehouse_id
      join public.product_variants v on v.id=l.variant_id left join public.units u on u.id=v.unit_id
      where l.below_min
    ), matches as (
      select * from totals where case metric when 'available' then available
        when 'damaged' then damaged when 'depleted' then depleted else false end
    ), selected as (
      select m.product_id,m.product_name,coalesce(min(p.warehouse_id) filter(where p.stocked),min(p.warehouse_id)) warehouse_id,bool_or(p.stocked) stocked
      from matches m join products p using(product_id)
      where case metric when 'available' then p.available when 'damaged' then p.damaged else p.ranged end
      group by m.product_id,m.product_name order by m.product_name,m.product_id limit take_n offset skip_n
    )
    select jsonb_build_object(
      'available',(select count(*) from totals where available),
      'depleted',(select count(*) from totals where depleted),
      'damaged',(select count(*) from totals where damaged),
      'low',(select count(*) from shortages),
      'total',case when metric is null or metric='low' then (select count(*) from shortages) else (select count(*) from matches) end,
      'sites',(select jsonb_agg(jsonb_build_object('warehouse_id',s.id,
        'available',(select count(*) from products where warehouse_id=s.id and available),
        'damaged',(select count(*) from products where warehouse_id=s.id and damaged),
        'low',(select count(*) from shortages where warehouse_id=s.id))) from sites s),
      'rows',case when metric is null or metric='low' then coalesce((
        select jsonb_agg((to_jsonb(r)-'severity') || jsonb_build_object('image_url',i.image_url)
          order by r.severity desc,r.product_id,r.variant_id,r.warehouse_id) from
        (select * from shortages order by severity desc,product_id,variant_id,warehouse_id limit take_n offset skip_n) r
        left join public.product_images i on i.product_id=r.product_id and i.is_primary and i.image_url like 'https://%'),'[]')
        else coalesce((select jsonb_agg(to_jsonb(r) order by product_name,product_id) from selected r),'[]') end)
      into result;
  else raise invalid_parameter_value; end if;
  return result || jsonb_build_object('as_of',statement_timestamp(),'scope',ids,'branch_id',branch,'complete',true);
end $$;
revoke all on function public.get_inventory_dashboard(jsonb) from public,anon;
grant execute on function public.get_inventory_dashboard(jsonb) to authenticated;
notify pgrst,'reload schema';
