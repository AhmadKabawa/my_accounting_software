-- CAT-10, B3/B5. Test project only: test vaude store with claude.
-- Cost adjustments do not carry branch_id. Revaluation journals link by
-- COST_ADJUSTMENT/source_id; if any linked branch is forbidden, hide the row.
-- No journal data is returned. Legacy unbatched adjustments remain separate.
begin;
create or replace function erp.visible_cost_adjustments()
returns setof public.cost_adjustments
language sql stable security definer set search_path to '' as $$
  select a.* from public.cost_adjustments a
  where auth.uid() is not null and erp.has_permission('costs.view')
    and not exists (
      select 1 from public.journal_entries j
      where j.source_type='COST_ADJUSTMENT' and j.source_id=a.id
        and j.branch_id is not null and not erp.can_access_branch(j.branch_id)
    );
$$;
revoke all on function erp.visible_cost_adjustments() from public,anon,authenticated;

create or replace function public.get_cost_adjustment_batches(
  p_product bigint default null,p_from timestamptz default null,
  p_to timestamptz default null,p_limit integer default 25,p_cursor bigint default null)
returns table(product_id bigint,event_id text,batch_id uuid,scope_json jsonb,
  occurred_at timestamptz,actor_id uuid,reason text,variant_count bigint,changes jsonb,batch_cursor bigint)
language sql stable security definer set search_path to '' as $$
  with visible as (
    select a.*,case when a.target_type='PRODUCT' then a.target_id else v.product_id end as pid,
      v.id as vid,v.sku
    from erp.visible_cost_adjustments() a
    left join public.product_variants v on a.target_type='VARIANT' and v.id=a.target_id
    where a.target_type in ('PRODUCT','VARIANT')
  ), grouped as (
    select a.pid,coalesce(a.batch_id::text,'cost:'||a.id::text) as eid,a.batch_id,
      jsonb_build_object('type',case when count(*)=1 then 'singleVariant' else 'variants' end,
        'variant_ids',coalesce(jsonb_agg(distinct a.vid) filter (where a.vid is not null),'[]'::jsonb)) as scope,
      max(a.created_at) as ts,(array_agg(a.created_by order by a.id desc))[1] as actor,
      (array_agg(a.reason order by a.id desc))[1] as why,count(distinct a.vid) as variants,
      jsonb_agg(jsonb_build_object('variant_id',a.vid,'sku',a.sku,'old_cost',a.old_cost_base,
        'new_cost',a.new_cost_base,'input_cost',a.input_cost,'currency_id',a.input_currency_id)
        order by a.id) as detail_values,max(a.id) as cursor_id
    from visible a
    where a.pid is not null and (p_product is null or a.pid=p_product)
    group by a.pid,coalesce(a.batch_id::text,'cost:'||a.id::text),a.batch_id
  )
  select g.pid,g.eid,g.batch_id,g.scope,g.ts,g.actor,g.why,g.variants,g.detail_values,g.cursor_id
  from grouped g
  where (p_from is null or g.ts>=p_from) and (p_to is null or g.ts<p_to)
    and (p_cursor is null or g.cursor_id<p_cursor)
  order by g.cursor_id desc limit greatest(1,least(coalesce(p_limit,25),100));
$$;
revoke all on function public.get_cost_adjustment_batches(bigint,timestamptz,timestamptz,integer,bigint) from public,anon;
grant execute on function public.get_cost_adjustment_batches(bigint,timestamptz,timestamptz,integer,bigint) to authenticated;

create or replace function public.get_product_activity(p_product bigint,p_modules text[] default null,
  p_variant_ids bigint[] default null,p_from timestamptz default null,p_to timestamptz default null)
returns table(module text,event_id text,batch_id uuid,scope_json jsonb,occurred_at timestamptz,actor_id uuid,
  reason text,variant_count bigint,changes jsonb)
language plpgsql stable security definer set search_path to '' as $$
begin
  if auth.uid() is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Product activity access denied');
  end if;
  if erp.has_permission('costs.view') and (p_modules is null or 'cost'=any(p_modules)) then
    return query
    select 'cost'::text,coalesce(a.batch_id::text,'cost:'||a.id::text),a.batch_id,
      jsonb_build_object('type',case when count(*)=1 then 'singleVariant' else 'variants' end,
        'variant_ids',jsonb_agg(distinct v.id)),
      max(a.created_at), (array_agg(a.created_by order by a.id desc))[1],
      (array_agg(a.reason order by a.id desc))[1],count(distinct v.id),
      jsonb_agg(jsonb_build_object('variant_id',v.id,'sku',v.sku,'old_cost',a.old_cost_base,
        'new_cost',a.new_cost_base) order by v.id,a.id)
    from erp.visible_cost_adjustments() a
    join public.product_variants v on v.id=a.target_id and a.target_type='VARIANT'
    where v.product_id=p_product and (p_variant_ids is null or v.id=any(p_variant_ids))
    group by coalesce(a.batch_id::text,'cost:'||a.id::text),a.batch_id
    having (p_from is null or max(a.created_at)>=p_from) and (p_to is null or max(a.created_at)<p_to)
    order by max(a.created_at) desc;
  end if;
  if erp.has_permission('inventory.view') and (p_modules is null or 'quantity'=any(p_modules)) then
    return query
    select 'quantity'::text,coalesce(m.batch_id::text,'stock:'||m.id::text),m.batch_id,
      jsonb_build_object('type',case when count(distinct v.id)=1 then 'singleVariant' else 'variants' end,
        'variant_ids',jsonb_agg(distinct v.id)),
      max(m.movement_date),(array_agg(m.created_by order by m.id desc))[1],
      (array_agg(m.notes order by m.id desc))[1],count(distinct v.id),
      jsonb_agg(jsonb_build_object('variant_id',v.id,'sku',v.sku,'quantity',m.quantity,
        'direction',m.direction) order by m.id)
    from public.stock_movements m
    join public.product_variants v on v.id=m.variant_id
    join public.warehouses w on w.id=m.warehouse_id
    where v.product_id=p_product and erp.can_access_branch(w.branch_id)
      and erp.can_access_warehouse(w.id)
      and (p_variant_ids is null or v.id=any(p_variant_ids))
    group by coalesce(m.batch_id::text,'stock:'||m.id::text),m.batch_id
    having (p_from is null or max(m.movement_date)>=p_from) and (p_to is null or max(m.movement_date)<p_to)
    order by max(m.movement_date) desc;
  end if;
end $$;
revoke all on function public.get_product_activity(bigint,text[],bigint[],timestamptz,timestamptz) from public,anon;
grant execute on function public.get_product_activity(bigint,text[],bigint[],timestamptz,timestamptz) to authenticated;
notify pgrst,'reload schema';
commit;
