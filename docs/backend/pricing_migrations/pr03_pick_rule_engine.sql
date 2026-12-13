-- pr03: محرك اختيار القاعدة الفائزة (مصدر واحد)

-- 1) دوال مساعدة للحساب
create or replace function erp.rule_base_price(p_cost numeric, p_method text, p_pct numeric)
returns numeric language sql immutable set search_path to '' as $$
  select case p_method
           when 'markup' then p_cost * (1 + p_pct / 100)
           when 'margin' then p_cost / (1 - p_pct / 100)
         end;
$$;

-- التقريب: increment السطر فقط إذا كانت عملة الإخراج = عملة القائمة الافتراضية، وإلا تقريب العملة
create or replace function erp.round_rule_price(p_amount numeric, p_currency bigint, p_list_currency bigint, p_line_increment numeric)
returns numeric language plpgsql stable security definer set search_path to '' as $$
begin
  if p_line_increment is not null and p_line_increment > 0 and p_currency = p_list_currency then
    return round(p_amount / p_line_increment) * p_line_increment;
  end if;
  return erp.round_currency(p_amount, p_currency);
end $$;

-- 2) كل القواعد المطابقة مرتبة (الأول = الفائز)
create or replace function erp.price_rule_candidates(p_product_id bigint, p_price_list_id bigint, p_at timestamptz default now())
returns table(rule_id bigint, rule_code text, rule_name text, line_id bigint, calculation_method text, percentage numeric,
              cost_basis text, rounding_increment numeric, priority integer, is_forced boolean, is_system boolean,
              scope_type text, specificity integer, win_rank bigint, is_winning boolean, reason text)
language plpgsql stable security definer set search_path to '' as $$
#variable_conflict use_column
begin
  return query
  with prod as (
    select p.id as pid, p.brand_id as pbrand, p.product_type_id as ptype
      from public.products p where p.id = p_product_id
  ), cand as (
    select r.id as c_rule_id, r.code as c_code, r.name as c_name, l.id as c_line_id,
           l.calculation_method as c_method, l.percentage as c_pct, l.cost_basis as c_basis,
           l.rounding_increment as c_inc, r.priority as c_priority, r.is_forced as c_forced, r.is_system as c_system,
           case when not x.has_targets then 6 else x.matched end as c_spec
      from public.price_rules r
      join public.price_rule_lines l on l.rule_id = r.id and l.price_list_id = p_price_list_id
      cross join prod p
      cross join lateral (
        select exists (select 1 from public.price_rule_targets t0 where t0.rule_id = r.id) as has_targets,
               (select min(case t.target_type
                  when 'product'      then case when t.target_id = p.pid then 1 end
                  when 'category'     then case when exists (select 1 from public.product_categories pc where pc.product_id = p.pid and pc.category_id = t.target_id) then 2 end
                  when 'tag'          then case when exists (select 1 from public.product_tags pt where pt.product_id = p.pid and pt.tag_id = t.target_id) then 3 end
                  when 'brand'        then case when p.pbrand = t.target_id then 4 end
                  when 'product_type' then case when p.ptype = t.target_id then 5 end
                end)
                from public.price_rule_targets t where t.rule_id = r.id) as matched
      ) x
     where r.status = 'active'
       and (r.valid_from is null or r.valid_from <= p_at)
       and (r.valid_to is null or r.valid_to > p_at)
       and l.is_active
       and l.calculation_method is not null and l.percentage is not null
       and (not x.has_targets or x.matched is not null)
  ), ranked as (
    select c.*,
           row_number() over (order by c.c_forced desc,
                                       case when c.c_forced then c.c_priority end asc nulls last,
                                       c.c_spec asc, c.c_priority asc, c.c_rule_id asc) as rk,
           count(*) over () as total,
           count(*) over (partition by c.c_forced, c.c_spec) as grp_cnt,
           min(c.c_priority) over (partition by c.c_forced, c.c_spec) as grp_min_pri,
           max(c.c_priority) over (partition by c.c_forced, c.c_spec) as grp_max_pri
      from cand c
  )
  select k.c_rule_id, k.c_code::text, k.c_name::text, k.c_line_id, k.c_method::text, k.c_pct, k.c_basis::text, k.c_inc,
         k.c_priority, k.c_forced, k.c_system,
         (case k.c_spec when 1 then 'product' when 2 then 'category' when 3 then 'tag'
                        when 4 then 'brand' when 5 then 'product_type' else 'global' end)::text,
         k.c_spec, k.rk, (k.rk = 1),
         (case when k.rk <> 1 then null
               when k.c_forced then 'FORCED'
               when k.total = 1 then 'ONLY_MATCH'
               when k.grp_cnt = 1 then 'SPECIFICITY'
               when k.grp_min_pri <> k.grp_max_pri then 'PRIORITY'
               else 'ID' end)::text
    from ranked k
   order by k.rk;
end $$;

-- 3) الفائزة فقط
create or replace function erp.pick_price_rule(p_product_id bigint, p_price_list_id bigint, p_at timestamptz default now())
returns table(rule_id bigint, rule_code text, rule_name text, line_id bigint, calculation_method text, percentage numeric,
              cost_basis text, rounding_increment numeric, priority integer, is_forced boolean, is_system boolean,
              scope_type text, specificity integer, win_rank bigint, is_winning boolean, reason text)
language sql stable security definer set search_path to '' as $$
  select * from erp.price_rule_candidates(p_product_id, p_price_list_id, p_at) c where c.is_winning;
$$;

revoke execute on function erp.rule_base_price(numeric,text,numeric),
  erp.round_rule_price(numeric,bigint,bigint,numeric),
  erp.price_rule_candidates(bigint,bigint,timestamptz),
  erp.pick_price_rule(bigint,bigint,timestamptz) from public, anon, authenticated;

-- 4) resolve_price (نفس التوقيع)
create or replace function public.resolve_price(p_variant bigint, p_price_list bigint, p_display_currency bigint default null, p_at timestamptz default now())
returns table(amount numeric, currency_id bigint, source text)
language plpgsql stable security definer set search_path to '' as $$
declare
  v_list_cur bigint; v_prod bigint; v_amt numeric; v_cur bigint; v_src text; v_cost numeric; v_w record;
begin
  select pl.currency_id into v_list_cur from public.price_lists pl where pl.id = p_price_list;
  if v_list_cur is null then perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار غير موجودة'); end if;
  select v.product_id into v_prod from public.product_variants v where v.id = p_variant;

  -- 1) سعر صريح للمتغير
  select vp.amount, vp.currency_id into v_amt, v_cur
    from public.variant_prices vp
   where vp.variant_id = p_variant and vp.price_list_id = p_price_list
     and (vp.valid_from is null or vp.valid_from <= p_at) and (vp.valid_to is null or vp.valid_to > p_at)
   order by vp.valid_from desc nulls last, vp.id desc limit 1;

  if v_amt is not null then
    v_src := 'VARIANT_PRICE';
  else
    -- 2) القاعدة الفائزة من المحرك الموحّد
    select * into v_w from erp.pick_price_rule(v_prod, p_price_list, p_at);
    if found then
      v_cost := erp.resolve_cost_basis(p_variant, p_at, v_w.cost_basis);
      if v_cost is not null then
        v_amt := erp.rule_base_price(v_cost, v_w.calculation_method, v_w.percentage)
                 / erp.resolve_rate(v_list_cur, null, p_at);
        v_cur := v_list_cur;
        v_src := 'RULE:' || v_w.rule_id || ':' || v_w.calculation_method;
      end if;
    end if;
  end if;

  if v_amt is null then return; end if;

  if p_display_currency is not null and p_display_currency <> v_cur then
    v_amt := v_amt * erp.resolve_rate(v_cur, null, p_at) / erp.resolve_rate(p_display_currency, null, p_at);
    v_cur := p_display_currency;
  end if;

  v_amt := erp.round_rule_price(v_amt, v_cur, v_list_cur, case when v_src like 'RULE:%' then v_w.rounding_increment end);

  return query select v_amt, v_cur,
    case when v_src like 'RULE:%' and not erp.has_any_permission(array['pricing.manage','costs.view']) then 'RULE' else v_src end;
end $$;

-- 5) get_product_applicable_rules (نفس التوقيع والأعمدة)
create or replace function public.get_product_applicable_rules(p_product_id bigint, p_price_list_id bigint)
returns table(rule_id bigint, rule_name text, rule_method text, rule_percentage numeric, priority integer, rank bigint,
              is_winning boolean, scope_type text, rule_cost_basis text)
language plpgsql stable security definer set search_path to '' as $$
begin
  if not (erp.has_permission('pricing.manage') or erp.has_permission('costs.view')) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','غير مصرح بقراءة قواعد التسعير');
  end if;
  if not exists (select 1 from public.products p where p.id = p_product_id) then
    perform erp.raise_err('ERP22','INVALID_STATE','المنتج غير موجود');
  end if;
  if not exists (select 1 from public.price_lists pl where pl.id = p_price_list_id and pl.is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار غير موجودة أو غير فعالة');
  end if;

  return query
  select c.rule_id::bigint, c.rule_name::text, c.calculation_method::text, c.percentage::numeric,
         c.priority::integer, c.win_rank::bigint, c.is_winning, c.scope_type::text, c.cost_basis::text
    from erp.price_rule_candidates(p_product_id, p_price_list_id, now()) c
   order by c.win_rank;
end $$;

-- 6) get_product_rule_pricing (نفس التوقيع والأعمدة)
create or replace function public.get_product_rule_pricing(p_product_id bigint, p_price_list_id bigint)
returns table(variant_id bigint, rule_id bigint, rule_name text, rule_method text, rule_percentage numeric,
              rule_cost_basis text, base_cost numeric, rule_price numeric, rule_status text)
language plpgsql stable security definer set search_path to '' as $$
declare
  v_now timestamptz := now();
  v_currency_id bigint;
  v_can_view_details boolean := erp.has_permission('pricing.manage') or erp.has_permission('costs.view');
  v_rule record;
  v_cost numeric; v_rate numeric; v_raw_price numeric;
  r record;
begin
  if not (erp.has_permission('catalog.manage') or erp.has_permission('pricing.manage') or erp.has_permission('costs.view')) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','غير مصرح بقراءة أسعار القواعد');
  end if;
  if not exists (select 1 from public.products p where p.id = p_product_id) then
    perform erp.raise_err('ERP22','INVALID_STATE','المنتج غير موجود');
  end if;

  select pl.currency_id into v_currency_id
    from public.price_lists pl where pl.id = p_price_list_id and pl.is_active;
  if v_currency_id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار غير موجودة أو غير فعالة');
  end if;

  select w.* into v_rule from erp.pick_price_rule(p_product_id, p_price_list_id, v_now) w;

  for r in select v.id as id from public.product_variants v where v.product_id = p_product_id order by v.id
  loop
    variant_id := r.id; rule_id := null; rule_name := null; rule_method := null; rule_percentage := null;
    rule_cost_basis := null; base_cost := null; rule_price := null;

    if v_rule.rule_id is null then
      rule_status := 'NO_RULE'; return next; continue;
    end if;

    rule_id := v_rule.rule_id;
    rule_name := v_rule.rule_name;
    rule_method := v_rule.calculation_method;
    rule_percentage := case when v_can_view_details then v_rule.percentage else null end;
    rule_cost_basis := case when v_can_view_details then v_rule.cost_basis else null end;

    begin
      v_cost := erp.resolve_cost_basis(r.id, v_now, v_rule.cost_basis);
    exception when sqlstate 'ERP15' then v_cost := null;
    end;
    if v_cost is null then
      rule_status := 'NO_COST'; return next; continue;
    end if;

    base_cost := case when v_can_view_details then v_cost else null end;
    begin
      v_rate := erp.resolve_rate(v_currency_id, null, v_now);
    exception when sqlstate 'ERP15' then
      rule_status := 'NO_RATE'; return next; continue;
    end;
    if v_rate is null or v_rate = 0 then
      rule_status := 'NO_RATE'; return next; continue;
    end if;

    v_raw_price := erp.rule_base_price(v_cost, v_rule.calculation_method, v_rule.percentage) / v_rate;
    rule_price := erp.round_rule_price(v_raw_price, v_currency_id, v_currency_id, v_rule.rounding_increment);
    rule_status := 'OK';
    return next;
  end loop;
end $$;

-- 7) حارس عدم التراجع: النتائج يجب أن تطابق لقطة ما قبل الدفعة تماماً
do $$
declare n int;
begin
  select count(*) into n
    from erp.pr_baseline_resolve b
    left join lateral public.resolve_price(b.variant_id, b.price_list_id, b.display_currency_id, now()) rp on true
   where (b.amount, b.currency_id, b.source) is distinct from (rp.amount, rp.currency_id, rp.source);
  if n > 0 then
    raise exception 'pr03 regression: % rows differ from baseline', n;
  end if;
end $$;