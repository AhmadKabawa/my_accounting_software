create or replace function erp.product_matching_targets(p_product_id bigint)
returns table(rule_id bigint, target_type text, target_id bigint, specificity integer)
language sql stable security definer set search_path to ''
as $f$
  select t.rule_id, t.target_type::text, t.target_id,
         case t.target_type when 'product' then 1 when 'category' then 2 when 'tag' then 3
                            when 'brand' then 4 when 'product_type' then 5 end
    from public.products p
    join public.price_rule_targets t on
         (t.target_type = 'product' and t.target_id = p.id)
      or (t.target_type = 'category' and exists (select 1 from public.product_categories pc where pc.product_id = p.id and pc.category_id = t.target_id))
      or (t.target_type = 'tag' and exists (select 1 from public.product_tags pt where pt.product_id = p.id and pt.tag_id = t.target_id))
      or (t.target_type = 'brand' and p.brand_id = t.target_id)
      or (t.target_type = 'product_type' and p.product_type_id = t.target_id)
   where p.id = p_product_id;
$f$;
revoke all on function erp.product_matching_targets(bigint) from public, anon, authenticated;
grant execute on function erp.product_matching_targets(bigint) to service_role;

create or replace function public.get_product_rule_assignments(p_product_id bigint)
returns table(rule_id bigint, code text, name text, status text, priority integer,
  is_forced boolean, is_system boolean, valid_from timestamptz, valid_to timestamptz,
  has_direct_target boolean, matched_via jsonb, price_list_ids bigint[], winning_price_list_ids bigint[])
language plpgsql stable security definer set search_path to ''
as $f$
#variable_conflict use_column
begin
  if not (erp.has_permission('pricing.manage') or erp.has_permission('costs.view')) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','غير مصرح بقراءة قواعد التسعير');
  end if;
  if not exists (select 1 from public.products p where p.id = p_product_id) then
    perform erp.raise_err('ERP22','INVALID_STATE','المنتج غير موجود');
  end if;

  return query
  with m as (
    select * from erp.product_matching_targets(p_product_id)
  ), wins as (
    select w.rule_id as rid, array_agg(pl.id order by pl.id) as lists
      from public.price_lists pl
      cross join lateral erp.pick_price_rule(p_product_id, pl.id, now()) w
     where pl.is_active and pl.merged_into_id is null
     group by w.rule_id
  )
  select r.id, r.code::text, r.name::text, r.status::text, r.priority, r.is_forced, r.is_system,
         r.valid_from, r.valid_to,
         exists (select 1 from m where m.rule_id = r.id and m.target_type = 'product'),
         coalesce((select jsonb_agg(jsonb_build_object(
                     'target_type', m.target_type, 'target_id', m.target_id,
                     'target_name', case m.target_type
                        when 'product' then (select x.name::text from public.products x where x.id = m.target_id)
                        when 'category' then (select x.name::text from public.categories x where x.id = m.target_id)
                        when 'tag' then (select x.name::text from public.tags x where x.id = m.target_id)
                        when 'brand' then (select x.name::text from public.brands x where x.id = m.target_id)
                        when 'product_type' then (select x.name::text from public.product_types x where x.id = m.target_id)
                     end) order by m.specificity, m.target_id)
                     from m where m.rule_id = r.id), '[]'::jsonb),
         coalesce((select array_agg(l.price_list_id order by l.price_list_id)
                     from public.price_rule_lines l where l.rule_id = r.id), '{}'::bigint[]),
         coalesce(w.lists, '{}'::bigint[])
    from public.price_rules r
    left join wins w on w.rid = r.id
   where r.is_system or exists (select 1 from m where m.rule_id = r.id)
   order by (w.lists is not null) desc, r.is_forced desc, r.priority, r.id;
end $f$;
revoke all on function public.get_product_rule_assignments(bigint) from public, anon;
grant execute on function public.get_product_rule_assignments(bigint) to authenticated, service_role;

create or replace function public.get_target_rules(p_target_type text, p_target_id bigint)
returns table(rule_id bigint, code text, name text, status text, priority integer,
  is_forced boolean, price_list_ids bigint[], targets_count integer)
language plpgsql stable security definer set search_path to ''
as $f$
#variable_conflict use_column
begin
  if not (erp.has_permission('pricing.manage') or erp.has_permission('costs.view')) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','غير مصرح بقراءة قواعد التسعير');
  end if;
  if p_target_type is null or p_target_type not in ('product','category','tag','brand','product_type') then
    perform erp.raise_err('ERP22','INVALID_STATE','نوع الهدف غير صالح', 'target_type=' || coalesce(p_target_type,'null'));
  end if;

  return query
  select r.id, r.code::text, r.name::text, r.status::text, r.priority, r.is_forced,
         coalesce((select array_agg(l.price_list_id order by l.price_list_id)
                     from public.price_rule_lines l where l.rule_id = r.id), '{}'::bigint[]),
         (select count(*)::integer from public.price_rule_targets t2 where t2.rule_id = r.id)
    from public.price_rules r
   where exists (select 1 from public.price_rule_targets t
                  where t.rule_id = r.id and t.target_type = p_target_type and t.target_id = p_target_id)
   order by r.is_forced desc, r.priority, r.id;
end $f$;
revoke all on function public.get_target_rules(text,bigint) from public, anon;
grant execute on function public.get_target_rules(text,bigint) to authenticated, service_role;

create index if not exists price_rule_targets_type_target_idx on public.price_rule_targets (target_type, target_id);