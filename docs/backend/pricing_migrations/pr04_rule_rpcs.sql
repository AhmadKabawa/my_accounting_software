-- pr04: دوال إدارة قواعد التسعير

-- مساعد: هل الهدف موجود وفعّال؟
create or replace function erp.pricing_target_is_active(p_type text, p_id bigint)
returns boolean language sql stable security definer set search_path to '' as $$
  select case p_type
    when 'product'      then exists (select 1 from public.products x where x.id = p_id and x.status <> 'archived')
    when 'category'     then exists (select 1 from public.categories x where x.id = p_id and x.is_active)
    when 'tag'          then exists (select 1 from public.tags x where x.id = p_id and x.is_active)
    when 'brand'        then exists (select 1 from public.brands x where x.id = p_id and x.is_active)
    when 'product_type' then exists (select 1 from public.product_types x where x.id = p_id and x.is_active)
    else false end;
$$;

-- مساعد: التفعيل يتطلب سطراً فعّالاً مكتملاً، وهدفاً واحداً على الأقل لغير الثابتة
create or replace function erp.assert_rule_activatable(p_rule_id bigint)
returns void language plpgsql stable security definer set search_path to '' as $$
declare v_sys boolean;
begin
  select r.is_system into v_sys from public.price_rules r where r.id = p_rule_id;
  if coalesce(v_sys, false) then return; end if;
  if exists (select 1 from public.price_rule_lines l where l.rule_id = p_rule_id and l.is_active
              and (l.calculation_method is null or l.percentage is null)) then
    perform erp.raise_err('ERP22','INVALID_STATE','يوجد سطر فعّال غير مكتمل (الطريقة والنسبة مطلوبتان)');
  end if;
  if not exists (select 1 from public.price_rule_lines l where l.rule_id = p_rule_id and l.is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE','التفعيل يتطلب سطراً فعّالاً واحداً على الأقل');
  end if;
  if not exists (select 1 from public.price_rule_targets t where t.rule_id = p_rule_id) then
    perform erp.raise_err('ERP22','INVALID_STATE','القاعدة غير الثابتة تحتاج هدفاً واحداً على الأقل؛ القاعدة العامة هي القاعدة الثابتة');
  end if;
end $$;

-- مساعد: تفصيل قاعدة كاملة بصيغة jsonb
create or replace function erp.pricing_rule_json(p_rule_id bigint)
returns jsonb language sql stable security definer set search_path to '' as $$
  select jsonb_build_object(
    'rule', jsonb_build_object('id', r.id, 'code', r.code, 'name', r.name, 'status', r.status, 'priority', r.priority,
              'is_forced', r.is_forced, 'is_system', r.is_system, 'valid_from', r.valid_from, 'valid_to', r.valid_to,
              'notes', r.notes, 'updated_at', r.updated_at),
    'lines', coalesce((select jsonb_agg(jsonb_build_object('id', l.id, 'price_list_id', l.price_list_id, 'price_list_code', pl.code,
                'calculation_method', l.calculation_method, 'percentage', l.percentage, 'cost_basis', l.cost_basis,
                'rounding_increment', l.rounding_increment, 'is_active', l.is_active) order by l.price_list_id)
              from public.price_rule_lines l join public.price_lists pl on pl.id = l.price_list_id where l.rule_id = r.id), '[]'::jsonb),
    'targets', coalesce((select jsonb_agg(jsonb_build_object('id', t.id, 'target_type', t.target_type, 'target_id', t.target_id,
                'target_name', case t.target_type
                    when 'product' then (select x.name from public.products x where x.id = t.target_id)
                    when 'category' then (select x.name from public.categories x where x.id = t.target_id)
                    when 'tag' then (select x.name from public.tags x where x.id = t.target_id)
                    when 'brand' then (select x.name from public.brands x where x.id = t.target_id)
                    when 'product_type' then (select x.name from public.product_types x where x.id = t.target_id) end,
                'is_active', erp.pricing_target_is_active(t.target_type, t.target_id)) order by t.target_type, t.target_id)
              from public.price_rule_targets t where t.rule_id = r.id), '[]'::jsonb))
  from public.price_rules r where r.id = p_rule_id;
$$;

revoke execute on function erp.pricing_target_is_active(text,bigint), erp.assert_rule_activatable(bigint), erp.pricing_rule_json(bigint)
  from public, anon, authenticated;

-- get_pricing_rule_detail
create or replace function public.get_pricing_rule_detail(p_rule_id bigint)
returns jsonb language plpgsql stable security definer set search_path to '' as $$
begin
  perform erp.require_perm(array['pricing.manage','costs.view']);
  if not exists (select 1 from public.price_rules r where r.id = p_rule_id) then
    perform erp.raise_err('ERP22','INVALID_STATE','قاعدة التسعير غير موجودة');
  end if;
  return erp.pricing_rule_json(p_rule_id);
end $$;

-- list_pricing_rules
create or replace function public.list_pricing_rules(
  p_status text default null, p_price_list_id bigint default null, p_search text default null,
  p_limit integer default 100, p_offset integer default 0)
returns table(rule_id bigint, code text, name text, status text, priority integer, is_forced boolean, is_system boolean,
              valid_from timestamptz, valid_to timestamptz, notes text, lines_count integer, active_lines_count integer,
              price_list_ids bigint[], targets_count integer, targets_summary jsonb, updated_at timestamptz, total_count bigint)
language plpgsql stable security definer set search_path to '' as $$
begin
  perform erp.require_perm(array['pricing.manage','costs.view']);
  if p_status is not null and p_status not in ('draft','active','disabled') then
    perform erp.raise_err('ERP22','INVALID_STATE','حالة القاعدة غير صالحة');
  end if;
  return query
  select r.id, r.code::text, r.name::text, r.status::text, r.priority, r.is_forced, r.is_system,
         r.valid_from, r.valid_to, r.notes,
         (select count(*)::int from public.price_rule_lines l where l.rule_id = r.id),
         (select count(*)::int from public.price_rule_lines l where l.rule_id = r.id and l.is_active),
         coalesce((select array_agg(l.price_list_id order by l.price_list_id) from public.price_rule_lines l where l.rule_id = r.id), '{}'::bigint[]),
         (select count(*)::int from public.price_rule_targets t where t.rule_id = r.id),
         coalesce((select jsonb_object_agg(s.target_type, s.n) from
                    (select t.target_type, count(*) n from public.price_rule_targets t where t.rule_id = r.id group by t.target_type) s), '{}'::jsonb),
         r.updated_at,
         count(*) over ()
    from public.price_rules r
   where (p_status is null or r.status = p_status)
     and (p_price_list_id is null or exists (select 1 from public.price_rule_lines l where l.rule_id = r.id and l.price_list_id = p_price_list_id))
     and (p_search is null or r.name ilike '%' || p_search || '%' or r.code ilike '%' || p_search || '%')
   order by r.is_system desc, r.is_forced desc, r.priority, r.id
   limit greatest(coalesce(p_limit, 100), 1) offset greatest(coalesce(p_offset, 0), 0);
end $$;

-- save_pricing_rule: إنشاء أو تعديل ذرّي
create or replace function public.save_pricing_rule(p_rule jsonb)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare
  v_id bigint; v_ex public.price_rules; v_new boolean;
  v_name text; v_status text; v_code text; v_prio integer; v_forced boolean;
  v_vfrom timestamptz; v_vto timestamptz; v_notes text;
  l jsonb; t jsonb; v_pl bigint; v_ttype text; v_tid bigint; v_seen bigint[] := '{}'; v_tseen text[] := '{}'; v_key text;
begin
  perform erp.require_perm(array['pricing.manage']);
  if p_rule is null or jsonb_typeof(p_rule) <> 'object' then
    perform erp.raise_err('ERP22','INVALID_STATE','بيانات القاعدة غير صالحة');
  end if;

  v_id := nullif(p_rule->>'id','')::bigint;
  v_new := v_id is null;
  if not v_new then
    select * into v_ex from public.price_rules r where r.id = v_id for update;
    if v_ex.id is null then perform erp.raise_err('ERP22','INVALID_STATE','قاعدة التسعير غير موجودة'); end if;
  end if;

  v_name   := case when p_rule ? 'name' then nullif(btrim(p_rule->>'name'),'') else v_ex.name end;
  v_status := case when p_rule ? 'status' then p_rule->>'status' else coalesce(v_ex.status,'draft') end;
  v_prio   := case when p_rule ? 'priority' then (p_rule->>'priority')::integer else coalesce(v_ex.priority,0) end;
  v_forced := case when p_rule ? 'is_forced' then (p_rule->>'is_forced')::boolean else coalesce(v_ex.is_forced,false) end;
  v_vfrom  := case when p_rule ? 'valid_from' then nullif(p_rule->>'valid_from','')::timestamptz else v_ex.valid_from end;
  v_vto    := case when p_rule ? 'valid_to' then nullif(p_rule->>'valid_to','')::timestamptz else v_ex.valid_to end;
  v_notes  := case when p_rule ? 'notes' then p_rule->>'notes' else v_ex.notes end;
  v_code   := case when p_rule ? 'code' then nullif(btrim(p_rule->>'code'),'') else v_ex.code end;

  if v_name is null then perform erp.raise_err('ERP22','INVALID_STATE','اسم القاعدة مطلوب'); end if;
  if v_status not in ('draft','active','disabled') then perform erp.raise_err('ERP22','INVALID_STATE','حالة القاعدة غير صالحة'); end if;
  if v_vfrom is not null and v_vto is not null and v_vto <= v_vfrom then
    perform erp.raise_err('ERP22','INVALID_STATE','نهاية الصلاحية يجب أن تكون بعد بدايتها');
  end if;
  if v_code is null then v_code := 'RULE-' || to_char(now(),'YYMMDD') || '-' || substr(replace(gen_random_uuid()::text,'-',''),1,6); end if;

  if not v_new and v_ex.is_system then
    if v_status <> 'active' then perform erp.raise_err('ERP22','INVALID_STATE','القاعدة العامة الثابتة لا تُعطَّل'); end if;
    if v_forced or v_vfrom is not null or v_vto is not null then
      perform erp.raise_err('ERP22','INVALID_STATE','القاعدة العامة الثابتة لا تقبل القسرية أو فترة صلاحية');
    end if;
    if p_rule ? 'targets' and jsonb_array_length(p_rule->'targets') > 0 then
      perform erp.raise_err('ERP22','INVALID_STATE','القاعدة العامة الثابتة لا تقبل أهدافاً');
    end if;
  end if;

  begin
    if v_new then
      insert into public.price_rules (code, name, status, priority, is_forced, valid_from, valid_to, notes, is_active)
      values (v_code, v_name, v_status, v_prio, v_forced, v_vfrom, v_vto, v_notes, v_status = 'active')
      returning id into v_id;
    else
      update public.price_rules r
         set code = v_code, name = v_name, status = v_status, priority = v_prio, is_forced = v_forced,
             valid_from = v_vfrom, valid_to = v_vto, notes = v_notes, is_active = (v_status = 'active')
       where r.id = v_id;
    end if;
  exception when unique_violation then
    perform erp.raise_err('ERP22','INVALID_STATE','كود القاعدة مستخدم من قبل', 'code=' || v_code);
  end;

  -- الأسطر (إن وُجد المفتاح: استبدال المجموعة بالكامل)
  if p_rule ? 'lines' then
    if jsonb_typeof(p_rule->'lines') <> 'array' then perform erp.raise_err('ERP22','INVALID_STATE','صيغة الأسطر غير صالحة'); end if;
    for l in select * from jsonb_array_elements(p_rule->'lines') loop
      v_pl := (l->>'price_list_id')::bigint;
      if v_pl is null or not exists (select 1 from public.price_lists pl where pl.id = v_pl and pl.is_active) then
        perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار في أحد الأسطر غير موجودة أو غير فعالة', 'price_list_id=' || coalesce(v_pl::text,'null'));
      end if;
      if v_pl = any(v_seen) then perform erp.raise_err('ERP22','INVALID_STATE','قائمة أسعار مكررة بين الأسطر', 'price_list_id=' || v_pl); end if;
      v_seen := v_seen || v_pl;
      begin
        insert into public.price_rule_lines (rule_id, price_list_id, calculation_method, percentage, cost_basis, rounding_increment, is_active)
        values (v_id, v_pl, nullif(l->>'calculation_method',''), nullif(l->>'percentage','')::numeric,
                coalesce(nullif(l->>'cost_basis',''), 'last_purchase'), nullif(l->>'rounding_increment','')::numeric,
                coalesce((l->>'is_active')::boolean, true))
        on conflict (rule_id, price_list_id) do update
          set calculation_method = excluded.calculation_method, percentage = excluded.percentage,
              cost_basis = excluded.cost_basis, rounding_increment = excluded.rounding_increment, is_active = excluded.is_active;
      exception when check_violation then
        perform erp.raise_err('ERP22','INVALID_STATE','طريقة الحساب أو النسبة أو أساس التكلفة غير صالح في أحد الأسطر', 'price_list_id=' || v_pl);
      end;
    end loop;
    delete from public.price_rule_lines x where x.rule_id = v_id and not (x.price_list_id = any(v_seen));
  end if;

  -- الأهداف (إن وُجد المفتاح: استبدال المجموعة بالكامل)
  if p_rule ? 'targets' then
    if jsonb_typeof(p_rule->'targets') <> 'array' then perform erp.raise_err('ERP22','INVALID_STATE','صيغة الأهداف غير صالحة'); end if;
    for t in select * from jsonb_array_elements(p_rule->'targets') loop
      v_ttype := t->>'target_type'; v_tid := (t->>'target_id')::bigint;
      if v_ttype is null or v_ttype not in ('product','category','tag','brand','product_type') then
        perform erp.raise_err('ERP22','INVALID_STATE','نوع الهدف غير صالح', 'target_type=' || coalesce(v_ttype,'null'));
      end if;
      if v_tid is null or not erp.pricing_target_is_active(v_ttype, v_tid) then
        perform erp.raise_err('ERP22','INVALID_STATE','الهدف غير موجود أو غير فعّال', format('target_type=%s;target_id=%s', v_ttype, coalesce(v_tid::text,'null')));
      end if;
      v_key := v_ttype || ':' || v_tid;
      if v_key = any(v_tseen) then continue; end if;
      v_tseen := v_tseen || v_key;
      insert into public.price_rule_targets (rule_id, target_type, target_id) values (v_id, v_ttype, v_tid)
      on conflict (rule_id, target_type, target_id) do nothing;
    end loop;
    delete from public.price_rule_targets x where x.rule_id = v_id and not ((x.target_type || ':' || x.target_id) = any(v_tseen));
  end if;

  if v_status = 'active' then perform erp.assert_rule_activatable(v_id); end if;

  return erp.pricing_rule_json(v_id);
end $$;

-- set_pricing_rule_status
create or replace function public.set_pricing_rule_status(p_rule_id bigint, p_status text)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare v_sys boolean;
begin
  perform erp.require_perm(array['pricing.manage']);
  if p_status is null or p_status not in ('draft','active','disabled') then
    perform erp.raise_err('ERP22','INVALID_STATE','حالة القاعدة غير صالحة');
  end if;
  select r.is_system into v_sys from public.price_rules r where r.id = p_rule_id for update;
  if not found then perform erp.raise_err('ERP22','INVALID_STATE','قاعدة التسعير غير موجودة'); end if;
  if v_sys and p_status <> 'active' then
    perform erp.raise_err('ERP22','INVALID_STATE','القاعدة العامة الثابتة لا تُعطَّل');
  end if;
  if p_status = 'active' then perform erp.assert_rule_activatable(p_rule_id); end if;
  update public.price_rules r set status = p_status, is_active = (p_status = 'active') where r.id = p_rule_id;
  return erp.pricing_rule_json(p_rule_id);
end $$;

-- delete_pricing_rule
create or replace function public.delete_pricing_rule(p_rule_id bigint)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare v_sys boolean;
begin
  perform erp.require_perm(array['pricing.manage']);
  select r.is_system into v_sys from public.price_rules r where r.id = p_rule_id for update;
  if not found then perform erp.raise_err('ERP22','INVALID_STATE','قاعدة التسعير غير موجودة'); end if;
  if v_sys then perform erp.raise_err('ERP22','INVALID_STATE','القاعدة العامة الثابتة لا تُحذف'); end if;
  delete from public.price_rules r where r.id = p_rule_id;
  return jsonb_build_object('deleted', true, 'rule_id', p_rule_id);
end $$;

-- add_rule_target / remove_rule_target
create or replace function public.add_rule_target(p_rule_id bigint, p_target_type text, p_target_id bigint)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare v_sys boolean; v_row public.price_rule_targets; v_existed boolean := false;
begin
  perform erp.require_perm(array['pricing.manage']);
  select r.is_system into v_sys from public.price_rules r where r.id = p_rule_id for update;
  if not found then perform erp.raise_err('ERP22','INVALID_STATE','قاعدة التسعير غير موجودة'); end if;
  if v_sys then perform erp.raise_err('ERP22','INVALID_STATE','القاعدة العامة الثابتة لا تقبل أهدافاً'); end if;
  if p_target_type is null or p_target_type not in ('product','category','tag','brand','product_type') then
    perform erp.raise_err('ERP22','INVALID_STATE','نوع الهدف غير صالح', 'target_type=' || coalesce(p_target_type,'null'));
  end if;
  if p_target_id is null or not erp.pricing_target_is_active(p_target_type, p_target_id) then
    perform erp.raise_err('ERP22','INVALID_STATE','الهدف غير موجود أو غير فعّال', format('target_type=%s;target_id=%s', p_target_type, coalesce(p_target_id::text,'null')));
  end if;
  select * into v_row from public.price_rule_targets t where t.rule_id = p_rule_id and t.target_type = p_target_type and t.target_id = p_target_id;
  if v_row.id is not null then
    v_existed := true;
  else
    insert into public.price_rule_targets (rule_id, target_type, target_id) values (p_rule_id, p_target_type, p_target_id) returning * into v_row;
  end if;
  return jsonb_build_object('id', v_row.id, 'rule_id', v_row.rule_id, 'target_type', v_row.target_type,
                            'target_id', v_row.target_id, 'already_existed', v_existed);
end $$;

create or replace function public.remove_rule_target(p_rule_id bigint, p_target_type text, p_target_id bigint)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare v_sys boolean; v_status text; v_n integer;
begin
  perform erp.require_perm(array['pricing.manage']);
  select r.is_system, r.status into v_sys, v_status from public.price_rules r where r.id = p_rule_id for update;
  if not found then perform erp.raise_err('ERP22','INVALID_STATE','قاعدة التسعير غير موجودة'); end if;
  if v_sys then perform erp.raise_err('ERP22','INVALID_STATE','القاعدة العامة الثابتة لا تقبل أهدافاً'); end if;
  if not exists (select 1 from public.price_rule_targets t where t.rule_id = p_rule_id and t.target_type = p_target_type and t.target_id = p_target_id) then
    perform erp.raise_err('ERP22','INVALID_STATE','الهدف غير مسند لهذه القاعدة');
  end if;
  select count(*) into v_n from public.price_rule_targets t where t.rule_id = p_rule_id;
  if v_n = 1 and v_status = 'active' then
    perform erp.raise_err('ERP22','INVALID_STATE','لا يمكن حذف آخر هدف لقاعدة فعّالة لأنها ستصبح عامة؛ عطّل القاعدة أو احذفها');
  end if;
  delete from public.price_rule_targets t where t.rule_id = p_rule_id and t.target_type = p_target_type and t.target_id = p_target_id;
  return jsonb_build_object('removed', true, 'rule_id', p_rule_id, 'target_type', p_target_type, 'target_id', p_target_id);
end $$;

-- الصلاحيات: للمصادقين فقط (والتحقق من pricing.manage داخل الدوال)
revoke execute on function public.get_pricing_rule_detail(bigint), public.list_pricing_rules(text,bigint,text,integer,integer),
  public.save_pricing_rule(jsonb), public.set_pricing_rule_status(bigint,text), public.delete_pricing_rule(bigint),
  public.add_rule_target(bigint,text,bigint), public.remove_rule_target(bigint,text,bigint) from public, anon;
grant execute on function public.get_pricing_rule_detail(bigint), public.list_pricing_rules(text,bigint,text,integer,integer),
  public.save_pricing_rule(jsonb), public.set_pricing_rule_status(bigint,text), public.delete_pricing_rule(bigint),
  public.add_rule_target(bigint,text,bigint), public.remove_rule_target(bigint,text,bigint) to authenticated, service_role;