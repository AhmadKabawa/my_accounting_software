-- Test project only: test vaude store with claude (mgtkjmkaydqrugvhplci).
-- Page products before obtaining their cost partitions from B9.
begin;

create or replace function public.get_product_cost_page(
  p_search text,
  p_currency bigint,
  p_offset integer,
  p_limit integer,
  p_ascending boolean
)
returns jsonb
language plpgsql stable security invoker set search_path to '' as $$
declare
  v_result jsonb;
  v_search text := lower(btrim(coalesce(p_search, '')));
begin
  if auth.uid() is null or not erp.has_permission('costs.view') then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Product cost access denied');
  end if;
  if p_offset is null or p_offset < 0 or p_limit is null
      or p_limit < 1 or p_limit > 50 or length(v_search) > 200 then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid product cost page');
  end if;

  with eligible as materialized (
    select p.id, p.name, max(c.updated_at) as updated_at
    from public.variant_costs c
    join public.product_variants v on v.id = c.variant_id and v.is_active
    join public.products p on p.id = v.product_id
    where (p_currency is null or c.currency_id = p_currency)
      and (
        v_search = '' or strpos(lower(p.name), v_search) > 0
        or exists (
          select 1 from public.product_variants matched
          where matched.product_id = p.id and matched.is_active and (
            strpos(lower(matched.sku), v_search) > 0 or
            strpos(lower(matched.variant_name), v_search) > 0
          )
        )
      )
    group by p.id, p.name
  ), page as materialized (
    select *, row_number() over (
      order by case when p_ascending then updated_at end asc nulls last,
               case when not p_ascending then updated_at end desc nulls last,
               id
    ) as position
    from eligible
    order by position
    offset p_offset limit p_limit
  ), measures as (
    select r.product_id, jsonb_agg(
      to_jsonb(r) || jsonb_build_object('variant_ids', (
        select coalesce(jsonb_agg(v.id order by v.id), '[]'::jsonb)
        from public.product_variants v
        left join public.variant_costs c on c.variant_id = v.id
        where v.product_id = r.product_id and v.is_active
          and c.currency_id is not distinct from r.currency_id
      ))
      order by r.measure, r.currency_id nulls last
    ) as rollups
    from public.get_product_rollups(
      array(select id from page),
      array['average_cost','last_purchase_cost'],
      null
    ) r
    where p_currency is null or r.currency_id = p_currency
    group by r.product_id
  )
  select jsonb_build_object(
    'total_count', (select count(*) from eligible),
    'items', coalesce(jsonb_agg(jsonb_build_object(
      'product_id', p.id,
      'product_name', p.name,
      'updated_at', p.updated_at,
      'rollups', coalesce(m.rollups, '[]'::jsonb)
    ) order by p.position), '[]'::jsonb)
  )
  into v_result
  from page p
  left join measures m on m.product_id = p.id;
  return v_result;
end;
$$;

revoke all on function public.get_product_cost_page(text,bigint,integer,integer,boolean)
  from public, anon;
grant execute on function public.get_product_cost_page(text,bigint,integer,integer,boolean)
  to authenticated;
notify pgrst,'reload schema';
commit;
