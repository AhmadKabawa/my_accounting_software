-- Include the display name for each price-list line in pricing rule detail JSON.
-- Keep the existing code field for stable identifiers and compatibility.
create or replace function erp.pricing_rule_json(p_rule_id bigint)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $function$
  select jsonb_build_object(
    'rule', jsonb_build_object(
      'id', r.id, 'code', r.code, 'name', r.name, 'status', r.status,
      'priority', r.priority, 'is_forced', r.is_forced, 'is_system', r.is_system,
      'valid_from', r.valid_from, 'valid_to', r.valid_to, 'notes', r.notes,
      'updated_at', r.updated_at
    ),
    'lines', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', l.id,
        'price_list_id', l.price_list_id,
        'price_list_code', pl.code,
        'price_list_name', pl.name,
        'calculation_method', l.calculation_method,
        'percentage', l.percentage,
        'cost_basis', l.cost_basis,
        'rounding_increment', l.rounding_increment,
        'is_active', l.is_active
      ) order by l.price_list_id)
      from public.price_rule_lines l
      join public.price_lists pl on pl.id = l.price_list_id
      where l.rule_id = r.id
    ), '[]'::jsonb),
    'targets', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', t.id,
        'target_type', t.target_type,
        'target_id', t.target_id,
        'target_name', case t.target_type
          when 'product' then (select x.name from public.products x where x.id = t.target_id)
          when 'category' then (select x.name from public.categories x where x.id = t.target_id)
          when 'tag' then (select x.name from public.tags x where x.id = t.target_id)
          when 'brand' then (select x.name from public.brands x where x.id = t.target_id)
          when 'product_type' then (select x.name from public.product_types x where x.id = t.target_id)
        end,
        'is_active', erp.pricing_target_is_active(t.target_type, t.target_id)
      ) order by t.target_type, t.target_id)
      from public.price_rule_targets t
      where t.rule_id = r.id
    ), '[]'::jsonb)
  )
  from public.price_rules r
  where r.id = p_rule_id;
$function$;

revoke all on function erp.pricing_rule_json(bigint) from public, anon, authenticated, service_role;
