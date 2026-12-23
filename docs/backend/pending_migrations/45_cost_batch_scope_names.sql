-- Test project only: test vaude store with claude (mgtkjmkaydqrugvhplci).
-- Preserve the existing signature, grants, visibility, grouping and cursor.
begin;

create or replace function public.get_cost_adjustment_batches(
  p_product bigint default null,p_from timestamptz default null,
  p_to timestamptz default null,p_limit integer default 25,p_cursor bigint default null)
returns table(product_id bigint,event_id text,batch_id uuid,scope_json jsonb,
  occurred_at timestamptz,actor_id uuid,reason text,variant_count bigint,changes jsonb,batch_cursor bigint)
language sql stable security definer set search_path to '' as $$
  with visible as (
    select a.*, case when a.target_type='PRODUCT' then a.target_id else v.product_id end as pid,
      v.id as vid,v.sku
    from erp.visible_cost_adjustments() a
    left join public.product_variants v on a.target_type='VARIANT' and v.id=a.target_id
    where a.target_type in ('PRODUCT','VARIANT')
  ), grouped as (
    select a.pid,coalesce(a.batch_id::text,'cost:'||a.id::text) as eid,a.batch_id,
      coalesce(array_agg(distinct a.vid order by a.vid) filter (where a.vid is not null),'{}') as ids,
      bool_or(a.target_type='PRODUCT') as product_target,
      max(a.created_at) as ts,(array_agg(a.created_by order by a.id desc))[1] as actor,
      (array_agg(a.reason order by a.id desc))[1] as why,count(distinct a.vid) as variants,
      jsonb_agg(jsonb_build_object('variant_id',a.vid,'sku',a.sku,'old_cost',a.old_cost_base,
        'new_cost',a.new_cost_base,'input_cost',a.input_cost,'currency_id',a.input_currency_id)
        order by a.id) as detail_values,max(a.id) as cursor_id
    from visible a
    where a.pid is not null and (p_product is null or a.pid=p_product)
    group by a.pid,coalesce(a.batch_id::text,'cost:'||a.id::text),a.batch_id
  ), page as (
    select g.* from grouped g
    where (p_from is null or g.ts>=p_from) and (p_to is null or g.ts<p_to)
      and (p_cursor is null or g.cursor_id<p_cursor)
    order by g.cursor_id desc limit greatest(1,least(coalesce(p_limit,25),100))
  )
  select g.pid,g.eid,g.batch_id,
    jsonb_build_object(
      'type', case
        when g.product_target or (g.variants > 0 and g.variants = matches.product_count)
          then 'wholeProduct'
        when d.has_colors and g.variants = matches.color_count then 'byColors'
        when d.has_sizes and g.variants = matches.size_count then 'bySizes'
        when d.has_colors and d.has_sizes and g.variants = matches.cell_count then 'byColorSize'
        when g.variants = 1 then 'singleVariant'
        else 'variants'
      end,
      'variant_ids', g.ids,
      'product_name', p.name,
      'color_names', array(
        select c.name from public.product_colors c
        where c.product_id = g.pid and c.id = any(d.color_ids)
        order by c.sort_order nulls last,c.id
      ),
      'size_names', array(
        select s.name from public.sizes s
        where s.id = any(d.size_ids) order by s.name,s.id
      )
    ),
    g.ts,g.actor,g.why,g.variants,g.detail_values,g.cursor_id
  from page g
  left join public.products p on p.id = g.pid
  cross join lateral (
    select array_agg(distinct v.product_color_id) filter (
             where v.product_color_id is not null) as color_ids,
           array_agg(distinct v.size_id) filter (where v.size_id is not null) as size_ids,
           bool_and(v.product_color_id is not null) as has_colors,
           bool_and(v.size_id is not null) as has_sizes
    from public.product_variants v
    where v.product_id = g.pid and v.id = any(g.ids)
  ) d
  cross join lateral (
    select count(*) as product_count,
           count(*) filter (where v.product_color_id = any(d.color_ids)) as color_count,
           count(*) filter (where v.size_id = any(d.size_ids)) as size_count,
           count(*) filter (where v.product_color_id = any(d.color_ids)
                              and v.size_id = any(d.size_ids)) as cell_count
    from public.product_variants v where v.product_id = g.pid
  ) matches
  order by g.cursor_id desc;
$$;

notify pgrst,'reload schema';
commit;
