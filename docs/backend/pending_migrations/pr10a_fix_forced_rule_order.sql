-- PR10a fix: forced rules are ranked by priority, then id; ordinary rules by specificity, priority, id.
-- The function signature and returned columns are unchanged.
create or replace function erp.price_rule_candidates(
  p_product_id bigint,
  p_price_list_id bigint,
  p_at timestamptz default now()
)
returns table (
  rule_id bigint, rule_code text, rule_name text, line_id bigint,
  calculation_method text, percentage numeric, cost_basis text,
  rounding_increment numeric, priority integer, is_forced boolean,
  is_system boolean, scope_type text, specificity integer,
  win_rank bigint, is_winning boolean, reason text
)
language plpgsql stable security definer set search_path to ''
as $function$
#variable_conflict use_column
begin
  return query
  with prod as (
    select p.id as pid, p.brand_id as pbrand, p.product_type_id as ptype
      from public.products p where p.id = p_product_id
  ), cand as (
    select r.id as c_rule_id, r.code as c_code, r.name as c_name,
           l.id as c_line_id, l.calculation_method as c_method,
           l.percentage as c_pct, l.cost_basis as c_basis,
           l.rounding_increment as c_inc, r.priority as c_priority,
           r.is_forced as c_forced, r.is_system as c_system,
           case when not x.has_targets then 6 else x.matched end as c_spec
      from public.price_rules r
      join public.price_rule_lines l on l.rule_id = r.id and l.price_list_id = p_price_list_id
      cross join prod p
      cross join lateral (
        select exists (select 1 from public.price_rule_targets t0 where t0.rule_id = r.id) as has_targets,
               (select min(case t.target_type
                  when 'product' then case when t.target_id = p.pid then 1 end
                  when 'category' then case when exists (
                    select 1 from public.product_categories pc
                     where pc.product_id = p.pid and pc.category_id = t.target_id
                  ) then 2 end
                  when 'tag' then case when exists (
                    select 1 from public.product_tags pt
                     where pt.product_id = p.pid and pt.tag_id = t.target_id
                  ) then 3 end
                  when 'brand' then case when p.pbrand = t.target_id then 4 end
                  when 'product_type' then case when p.ptype = t.target_id then 5 end
                end) from public.price_rule_targets t where t.rule_id = r.id
               ) as matched
      ) x
     where r.status = 'active'
       and (r.valid_from is null or r.valid_from <= p_at)
       and (r.valid_to is null or r.valid_to > p_at)
       and l.is_active and l.calculation_method is not null and l.percentage is not null
       and (not x.has_targets or x.matched is not null)
  ), ranked as (
    select c.*,
           row_number() over (
             order by c.c_forced desc,
                      case when c.c_forced then c.c_priority end asc nulls last,
                      case when not c.c_forced then c.c_spec end asc nulls last,
                      case when not c.c_forced then c.c_priority end asc nulls last,
                      c.c_rule_id asc
           ) as rk,
           count(*) over () as total,
           count(*) over (partition by c.c_forced, c.c_spec) as grp_cnt,
           min(c.c_priority) over (partition by c.c_forced, c.c_spec) as grp_min_pri,
           max(c.c_priority) over (partition by c.c_forced, c.c_spec) as grp_max_pri
      from cand c
  )
  select k.c_rule_id, k.c_code::text, k.c_name::text, k.c_line_id,
         k.c_method::text, k.c_pct, k.c_basis::text, k.c_inc,
         k.c_priority, k.c_forced, k.c_system,
         (case k.c_spec when 1 then 'product' when 2 then 'category'
                        when 3 then 'tag' when 4 then 'brand'
                        when 5 then 'product_type' else 'global' end)::text,
         k.c_spec, k.rk, (k.rk = 1),
         (case when k.rk <> 1 then null when k.c_forced then 'FORCED'
               when k.total = 1 then 'ONLY_MATCH'
               when k.grp_cnt = 1 then 'SPECIFICITY'
               when k.grp_min_pri <> k.grp_max_pri then 'PRIORITY'
               else 'ID' end)::text
    from ranked k order by k.rk;
end
$function$;
notify pgrst, 'reload schema';
