-- CAT-02 Sales Units: expose global non-forced rules for context, but never
-- allow a product-level "link existing" operation to turn a global rule into
-- a scoped rule. This artifact is pending and must not be applied to a live DB.
--
-- Preserve the established assignment payload and winner calculation. The
-- only read change is to include non-forced, non-system rules with no targets;
-- they are returned with has_direct_target=false and matched_via=[].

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
   where r.is_system
      or exists (select 1 from m where m.rule_id = r.id)
      or (
        not r.is_forced
        and not exists (
          select 1 from public.price_rule_targets t where t.rule_id = r.id
        )
      )
   order by (w.lists is not null) desc, r.is_forced desc, r.priority, r.id;
end
$f$;

revoke all on function public.get_product_rule_assignments(bigint) from public, anon;
grant execute on function public.get_product_rule_assignments(bigint) to authenticated, service_role;

-- A global rule is context-only in the product panel. It cannot be linked
-- directly to a product; users must manage its scope in the Pricing Rules
-- screen. Existing targeted rules can still receive additional targets.
create or replace function public.add_rule_target(p_rule_id bigint, p_target_type text, p_target_id bigint)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare v_sys boolean; v_row public.price_rule_targets; v_existed boolean := false;
begin
  perform erp.require_perm(array['pricing.manage']);
  select r.is_system into v_sys from public.price_rules r where r.id = p_rule_id for update;
  if not found then perform erp.raise_err('ERP22','INVALID_STATE','قاعدة التسعير غير موجودة'); end if;
  if v_sys then perform erp.raise_err('ERP22','INVALID_STATE','القاعدة العامة الثابتة لا تقبل أهدافاً'); end if;
  if not exists (select 1 from public.price_rule_targets t where t.rule_id = p_rule_id) then
    perform erp.raise_err('ERP22','INVALID_STATE','القاعدة العامة لا تُربط من شاشة المنتج؛ أدر نطاقها من شاشة قواعد التسعير');
  end if;
  if p_target_type is null or p_target_type not in ('product','category','tag','brand','product_type') then
    perform erp.raise_err('ERP22','INVALID_STATE','نوع الهدف غير صالح', 'target_type=' || coalesce(p_target_type,'null'));
  end if;
  if p_target_id is null or not erp.pricing_target_is_active(p_target_type, p_target_id) then
    perform erp.raise_err('ERP22','INVALID_STATE','الهدف غير موجود أو غير فعّال', format('target_type=%s;target_id=%s', p_target_type, coalesce(p_target_id::text,'null')));
  end if;
  select * into v_row from public.price_rule_targets t
   where t.rule_id = p_rule_id and t.target_type = p_target_type and t.target_id = p_target_id;
  if v_row.id is not null then
    v_existed := true;
  else
    insert into public.price_rule_targets (rule_id, target_type, target_id)
    values (p_rule_id, p_target_type, p_target_id) returning * into v_row;
  end if;
  return jsonb_build_object('id', v_row.id, 'rule_id', v_row.rule_id, 'target_type', v_row.target_type,
                            'target_id', v_row.target_id, 'already_existed', v_existed);
end $$;

revoke execute on function public.add_rule_target(bigint,text,bigint) from public, anon;
grant execute on function public.add_rule_target(bigint,text,bigint) to authenticated, service_role;
