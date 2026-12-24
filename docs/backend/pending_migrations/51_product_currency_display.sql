-- Additive currency display contracts; existing B9/B78 remain unchanged.
-- Test project only until reviewed and released through the normal process.
begin;

create or replace function public.get_product_rollups_with_currency(
  p_product_ids bigint[], p_measures text[], p_branch bigint default null
)
returns table(product_id bigint, measure text, currency_id bigint, unit_id bigint,
  price_list_id bigint, minimum text, maximum text, distinct_count bigint,
  total text, missing_count bigint, variant_count bigint, out_of_stock_count bigint,
  currency_code text)
language sql stable security invoker set search_path to '' as $$
  select r.*, c.code::text
  from public.get_product_rollups(p_product_ids, p_measures, p_branch) r
  left join public.currencies c on c.id = r.currency_id;
$$;
revoke all on function public.get_product_rollups_with_currency(bigint[],text[],bigint) from public, anon;
grant execute on function public.get_product_rollups_with_currency(bigint[],text[],bigint) to authenticated;

create or replace function public.get_product_variant_facts_with_currency(
  p_product bigint, p_branch bigint default null, p_price_list bigint default null
)
returns table(variant_id bigint, price numeric, price_currency_id bigint,
  quantity numeric, unit_id bigint, average_cost numeric, last_purchase_cost numeric,
  cost_currency_id bigint, is_active boolean, price_currency_code text, cost_currency_code text)
language sql stable security invoker set search_path to '' as $$
  select f.*, pc.code::text, cc.code::text
  from public.get_product_variant_facts(p_product, p_branch, p_price_list) f
  left join public.currencies pc on pc.id = f.price_currency_id
  left join public.currencies cc on cc.id = f.cost_currency_id;
$$;
revoke all on function public.get_product_variant_facts_with_currency(bigint,bigint,bigint) from public, anon;
grant execute on function public.get_product_variant_facts_with_currency(bigint,bigint,bigint) to authenticated;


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
      to_jsonb(r) || jsonb_build_object('currency_code', (select c.code from public.currencies c where c.id = r.currency_id), 'variant_ids', (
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
