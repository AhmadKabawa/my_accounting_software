-- One-call pricing-rule list payload for the Flutter repository.
-- Reuses the existing list filters/permission gate and the canonical detail
-- serializer so line and target data are not fetched with an N+1 request pattern.
create or replace function public.list_pricing_rule_details(
  p_status text default null,
  p_price_list_id bigint default null,
  p_search text default null,
  p_limit integer default 100,
  p_offset integer default 0
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $function$
declare
  v_result jsonb;
begin
  perform erp.require_perm(array['pricing.manage','costs.view']);

  select coalesce(
    jsonb_agg(erp.pricing_rule_json(r.rule_id) order by r.is_system desc, r.is_forced desc, r.priority, r.rule_id),
    '[]'::jsonb
  )
    into v_result
    from public.list_pricing_rules(
      p_status,
      p_price_list_id,
      p_search,
      p_limit,
      p_offset
    ) r;

  return v_result;
end;
$function$;

revoke all on function public.list_pricing_rule_details(text,bigint,text,integer,integer) from public, anon, service_role;
grant execute on function public.list_pricing_rule_details(text,bigint,text,integer,integer) to authenticated;

comment on function public.list_pricing_rule_details(text,bigint,text,integer,integer) is
  'Lists pricing rules with complete lines and targets in one authenticated request; requires pricing.manage or costs.view.';
