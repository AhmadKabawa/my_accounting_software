create function pg_temp.swap(p_def text, p_old text, p_new text) returns text language plpgsql as $$
begin
  if length(p_def) - length(replace(p_def, p_old, '')) <> length(p_old) then
    raise exception 'Unexpected definition near: %', p_old;
  end if;
  return replace(p_def, p_old, p_new);
end $$;

do $$
declare d text;
begin
  d := pg_get_functiondef('public.get_product_cost_page(text,bigint,integer,integer,boolean)'::regprocedure);
  d := pg_temp.swap(d, 'public.get_product_cost_page(', 'public.get_product_cost_page_sorted(');
  d := pg_temp.swap(d, 'p_ascending boolean)', 'p_ascending boolean, p_sort text DEFAULT ''updatedAt''::text)');
  d := pg_temp.swap(d, 'or length(v_search) > 200 then',
    'or length(v_search) > 200 or p_sort is null or p_sort not in (''updatedAt'',''productName'') then');
  d := pg_temp.swap(d, 'order by case when p_ascending then updated_at end asc nulls last,',
    'order by case when p_sort = ''productName'' and p_ascending then lower(name) end asc,
               case when p_sort = ''productName'' and not p_ascending then lower(name) end desc,
               case when p_sort = ''updatedAt'' and p_ascending then updated_at end asc nulls last,');
  d := pg_temp.swap(d, 'case when not p_ascending then updated_at end desc nulls last,',
    'case when p_sort = ''updatedAt'' and not p_ascending then updated_at end desc nulls last,');
  execute d;

  d := pg_get_functiondef('public.list_pricing_rules(text,bigint,text,integer,integer)'::regprocedure);
  d := pg_temp.swap(d, 'public.list_pricing_rules(', 'public.list_pricing_rules_sorted(');
  d := pg_temp.swap(d, 'p_offset integer DEFAULT 0)',
    'p_offset integer DEFAULT 0, p_sort text DEFAULT NULL::text, p_ascending boolean DEFAULT true)');
  d := pg_temp.swap(d, 'return query',
    'if p_sort is not null and p_sort not in (''priority'',''name'') then
    perform erp.raise_err(''ERP22'',''INVALID_STATE'',''حقل الفرز غير صالح'');
  end if;
  return query');
  d := pg_temp.swap(d, 'order by r.is_system desc, r.is_forced desc, r.priority, r.id',
    'order by case when p_sort is null then r.is_system end desc,
            case when p_sort is null then r.is_forced end desc,
            case when p_sort is null then r.priority end,
            case when p_sort = ''priority'' and coalesce(p_ascending,true) then r.priority end asc,
            case when p_sort = ''priority'' and not coalesce(p_ascending,true) then r.priority end desc,
            case when p_sort = ''name'' and coalesce(p_ascending,true) then lower(r.name) end asc,
            case when p_sort = ''name'' and not coalesce(p_ascending,true) then lower(r.name) end desc,
            r.id');
  execute d;
end $$;

create function public.get_cost_adjustment_batches_sorted(
  p_product bigint default null, p_from timestamptz default null, p_to timestamptz default null,
  p_limit integer default 25, p_sort text default 'date', p_ascending boolean default false,
  p_cursor bigint default null, p_cursor_time timestamptz default null, p_cursor_product bigint default null
) returns table(product_id bigint, event_id text, batch_id uuid, scope_json jsonb, occurred_at timestamptz,
  actor_id uuid, reason text, variant_count bigint, changes jsonb, batch_cursor bigint)
language plpgsql stable security definer set search_path to ''
as $$
#variable_conflict use_column
declare v_asc boolean := coalesce(p_ascending, false);
begin
  if p_sort is null or p_sort not in ('date','product')
     or (p_cursor is not null and ((p_sort = 'date' and p_cursor_time is null)
         or (p_sort = 'product' and p_cursor_product is null))) then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid cost history sort or cursor');
  end if;
  return query
  with visible as (
    select a.*, case when a.target_type='PRODUCT' then a.target_id else v.product_id end as pid,
      v.id as vid, v.sku
    from erp.visible_cost_adjustments() a
    left join public.product_variants v on a.target_type='VARIANT' and v.id=a.target_id
    where a.target_type in ('PRODUCT','VARIANT')
  ), grouped as (
    select a.pid, coalesce(a.batch_id::text,'cost:'||a.id::text) as eid, a.batch_id as bid,
      jsonb_build_object('type',case when count(*)=1 then 'singleVariant' else 'variants' end,
        'variant_ids',coalesce(jsonb_agg(distinct a.vid) filter (where a.vid is not null),'[]'::jsonb)) as scope,
      max(a.created_at) as ts, (array_agg(a.created_by order by a.id desc))[1] as actor,
      (array_agg(a.reason order by a.id desc))[1] as why, count(distinct a.vid) as variants,
      jsonb_agg(jsonb_build_object('variant_id',a.vid,'sku',a.sku,'old_cost',a.old_cost_base,
        'new_cost',a.new_cost_base,'input_cost',a.input_cost,'currency_id',a.input_currency_id)
        order by a.id) as detail_values, max(a.id) as cursor_id
    from visible a
    where a.pid is not null and (p_product is null or a.pid = p_product)
    group by a.pid, coalesce(a.batch_id::text,'cost:'||a.id::text), a.batch_id
  )
  select g.pid, g.eid, g.bid, g.scope, g.ts, g.actor, g.why, g.variants, g.detail_values, g.cursor_id
  from grouped g
  where (p_from is null or g.ts >= p_from) and (p_to is null or g.ts < p_to)
    and (p_cursor is null
      or (p_sort='date' and v_asc and (g.ts, g.cursor_id) > (p_cursor_time, p_cursor))
      or (p_sort='date' and not v_asc and (g.ts, g.cursor_id) < (p_cursor_time, p_cursor))
      or (p_sort='product' and v_asc and (g.pid, g.cursor_id) > (p_cursor_product, p_cursor))
      or (p_sort='product' and not v_asc and (g.pid, g.cursor_id) < (p_cursor_product, p_cursor)))
  order by
    case when p_sort='date' and v_asc then g.ts end asc,
    case when p_sort='date' and not v_asc then g.ts end desc,
    case when p_sort='product' and v_asc then g.pid end asc,
    case when p_sort='product' and not v_asc then g.pid end desc,
    case when v_asc then g.cursor_id end asc,
    case when not v_asc then g.cursor_id end desc
  limit greatest(1, least(coalesce(p_limit,25), 100));
end $$;

revoke all on function public.get_product_cost_page_sorted(text,bigint,integer,integer,boolean,text),
  public.list_pricing_rules_sorted(text,bigint,text,integer,integer,text,boolean),
  public.get_cost_adjustment_batches_sorted(bigint,timestamptz,timestamptz,integer,text,boolean,bigint,timestamptz,bigint)
  from public, anon;
grant execute on function public.get_product_cost_page_sorted(text,bigint,integer,integer,boolean,text),
  public.list_pricing_rules_sorted(text,bigint,text,integer,integer,text,boolean),
  public.get_cost_adjustment_batches_sorted(bigint,timestamptz,timestamptz,integer,text,boolean,bigint,timestamptz,bigint)
  to authenticated;
notify pgrst, 'reload schema';
