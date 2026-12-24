-- Test project only: test vaude store with claude (mgtkjmkaydqrugvhplci).
-- Additive overload. B4 identity and B9 permissions remain authoritative.
begin;

create or replace function public.get_product_context(
  p_product bigint, p_rollup_branch bigint
)
returns jsonb
language plpgsql stable security invoker set search_path to '' as $$
declare
  v_context jsonb;
  v_price jsonb := '[]'::jsonb;
  v_measures jsonb;
begin
  v_context := public.get_product_context(p_product);

  begin
    select coalesce(jsonb_agg(to_jsonb(r) || jsonb_build_object(
      'currency_code', (select c.code from public.currencies c where c.id = r.currency_id),
      'variant_ids', (
        select jsonb_agg(v.id order by v.id)
        from public.product_variants v
        where v.product_id = r.product_id and v.is_active
      )
    )), '[]'::jsonb)
    into v_price
    from public.get_product_rollups(array[p_product], array['price'], p_rollup_branch) r;
  exception when sqlstate 'ERP15' then
    -- Missing FX suppresses price without losing inventory or accounting cost.
    v_price := '[]'::jsonb;
  end;

  select coalesce(jsonb_agg(to_jsonb(r) || jsonb_build_object(
    'currency_code', (select c.code from public.currencies c where c.id = r.currency_id),
      'variant_ids', (
      select jsonb_agg(v.id order by v.id)
      from public.product_variants v
      where v.product_id = r.product_id and v.is_active
        and v.unit_id is not distinct from r.unit_id
    )
  )), '[]'::jsonb)
  into v_measures
  from public.get_product_rollups(array[p_product], array['quantity'], p_rollup_branch) r;

  if erp.has_permission('costs.view') then
    select v_measures || coalesce(jsonb_agg(to_jsonb(r) || jsonb_build_object(
      'currency_code', (select c.code from public.currencies c where c.id = r.currency_id),
      'variant_ids', (
        select jsonb_agg(v.id order by v.id)
        from public.product_variants v
        left join public.variant_costs c on c.variant_id = v.id
        where v.product_id = r.product_id and v.is_active
          and c.currency_id is not distinct from r.currency_id
      )
    )), '[]'::jsonb)
    into v_measures
    from public.get_product_rollups(array[p_product], array['average_cost'], p_rollup_branch) r;
  end if;

  return v_context || jsonb_build_object('rollups', v_price || v_measures);
end;
$$;

revoke all on function public.get_product_context(bigint,bigint) from public, anon;
grant execute on function public.get_product_context(bigint,bigint) to authenticated;
notify pgrst,'reload schema';
commit;
