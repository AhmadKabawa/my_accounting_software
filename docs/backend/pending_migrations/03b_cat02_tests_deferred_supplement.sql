-- =====================================================================
-- 03b_cat02_tests_deferred_supplement.sql  — ملحق أضافه مساعد المالك (ليس ضمن حزمة v1 الأصلية)
-- السبب: trg_materials_total وtrg_check_color_components هما CONSTRAINT TRIGGER مؤجَّلان (DEFERRABLE INITIALLY DEFERRED)،
--        فلا يُطلقان إلا عند COMMIT؛ و03 ينتهي بـ ROLLBACK فلا يصل إليهما، فيفشل T4 حرفياً.
-- الحل هنا: set constraints all immediate بعد الاستدعاء لإجبار التقييم داخل المعاملة. يضيف T6b (مجموع 70 يُرفض).
-- يُشغَّل بعد 01 و02. ينتهي بـ exception مقصود 'SUPPLEMENTAL_ALL_PASS: ...' كعلامة نجاح (يضمن rollback كاملاً).
-- نُفِّذ فعلاً على mgtkjmkaydqrugvhplci بتاريخ 2026-11-30: ظهرت العلامة بنجاح كل الاختبارات.
-- =====================================================================
begin;

select set_config('test.uid',
  coalesce((select ur.user_id::text from public.user_roles ur join public.roles r on r.id = ur.role_id
             where r.code = 'SUPER_ADMIN' order by ur.id limit 1), ''), true);

set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', current_setting('test.uid'), 'role', 'authenticated')::text, true);

do $$
declare
  pid bigint; ts timestamptz; ts0 timestamptz; r jsonb;
  t_type bigint; red bigint; blk bigint; m1 bigint; m2 bigint;
  cat1 bigint; sz bigint; cid bigint; res text := '';
begin
  select id into t_type from public.product_types where code='T43_TYPE';
  select id into red  from public.colors    where code='T43_RED';
  select id into blk  from public.colors    where code='T43_BLACK';
  select id into m1   from public.materials where code='T43_COTTON';
  select id into m2   from public.materials where code='T43_POLY';
  select id into cat1 from public.categories where slug='t43-cat-1';
  select id into sz   from public.sizes where code='T43_SG_M_M';

  insert into public.products(name, slug, product_type_id)
    values ('T43 اختبار', 't43-test-'||floor(random()*1000000)::int, t_type)
    returning id, updated_at into pid, ts;
  ts0 := ts;

  -- T1 (+ فحص الـ triggers المؤجلة فوراً)
  r := public.save_product_definition(pid, ts, jsonb_build_object(
    'header', jsonb_build_object('name','T43 معدّل'),
    'categories', jsonb_build_array(jsonb_build_object('category_id',cat1,'is_primary',true)),
    'colors', jsonb_build_array(jsonb_build_object('temp_id','n1','name','أحمر/أسود',
        'components', jsonb_build_array(
          jsonb_build_object('color_id',red,'percentage',60,'is_primary',true),
          jsonb_build_object('color_id',blk,'percentage',40)))),
    'descriptive', jsonb_build_object('materials', jsonb_build_array(
        jsonb_build_object('material_id',m1,'percentage',60,'is_primary',true),
        jsonb_build_object('material_id',m2,'percentage',40)))));
  set constraints all immediate; set constraints all deferred;
  ts  := (r->>'updated_at')::timestamptz;
  cid := (r->'color_id_map'->>'n1')::bigint;
  assert cid is not null and ts >= ts0, 'T1';
  assert (select count(*) from public.product_color_components where product_color_id = cid) = 2, 'T1 comps';
  assert (select count(*) from public.product_materials where product_id = pid) = 2, 'T1 mats';
  res := res || 'T1 PASS; ';

  -- T2 ERP30 + null
  begin
    perform public.save_product_definition(pid, ts - interval '1 second', '{}'::jsonb);
    raise exception 'T2 FAIL a';
  exception when others then
    if sqlerrm like 'T2 FAIL%' then raise; end if;
    if sqlstate <> 'ERP30' then raise exception 'T2 FAIL: % %', sqlstate, sqlerrm; end if;
  end;
  begin
    perform public.save_product_definition(pid, null, '{}'::jsonb);
    raise exception 'T2 FAIL b';
  exception when others then
    if sqlerrm like 'T2 FAIL%' then raise; end if;
    if sqlstate <> 'ERP30' then raise exception 'T2 FAIL null: % %', sqlstate, sqlerrm; end if;
  end;
  res := res || 'T2 PASS; ';

  -- T2b ms
  r := public.save_product_definition(pid, date_trunc('milliseconds', ts), '{}'::jsonb);
  ts := (r->>'updated_at')::timestamptz;
  res := res || 'T2b PASS; ';

  -- T8
  begin
    perform public.save_product_definition(pid, ts, jsonb_build_object('color', '[]'::jsonb));
    raise exception 'T8 FAIL a';
  exception when others then
    if sqlerrm like 'T8 FAIL%' then raise; end if;
    if sqlstate <> 'ERP22' then raise exception 'T8 FAIL: % %', sqlstate, sqlerrm; end if;
  end;
  res := res || 'T8 PASS; ';

  -- T9
  begin
    perform public.save_product_definition(pid, ts, jsonb_build_object('header', jsonb_build_object('status','published')));
    raise exception 'T9 FAIL a';
  exception when others then
    if sqlerrm like 'T9 FAIL%' then raise; end if;
    if sqlstate <> 'ERP22' then raise exception 'T9 FAIL: % %', sqlstate, sqlerrm; end if;
  end;
  assert (select status from public.products where id = pid) = 'draft', 'T9 status';
  res := res || 'T9 PASS; ';

  -- T3 ذرية
  begin
    perform public.save_product_definition(pid, ts, jsonb_build_object(
      'categories', '[]'::jsonb,
      'attributes', jsonb_build_array(jsonb_build_object('attribute_id',-1,'value_text','x'))));
    raise exception 'T3 FAIL a';
  exception when others then
    if sqlerrm like 'T3 FAIL%' then raise; end if;
  end;
  assert (select count(*) from public.product_categories where product_id = pid) = 1, 'T3 cats';
  assert (select updated_at from public.products where id = pid) = ts, 'T3 ts';
  res := res || 'T3 PASS; ';

  -- T4 مع فرض تقييم المؤجَّل
  begin
    perform public.save_product_definition(pid, ts, jsonb_build_object('descriptive',
      jsonb_build_object('materials', jsonb_build_array(
        jsonb_build_object('material_id',m1,'percentage',50,'is_primary',true),
        jsonb_build_object('material_id',m2,'percentage',30)))));
    set constraints all immediate;
    raise exception 'T4 FAIL: قُبل مجموع 80';
  exception when others then
    if sqlerrm like 'T4 FAIL%' then raise; end if;
  end;
  set constraints all deferred;
  assert (select sum(percentage) from public.product_materials where product_id = pid) = 100, 'T4 sum';
  res := res || 'T4 PASS (مع set constraints immediate); ';

  -- T5
  r := public.save_product_definition(pid, ts, jsonb_build_object('descriptive',
        jsonb_build_object('materials', jsonb_build_array(
          jsonb_build_object('material_id',m1,'percentage',100,'is_primary',true)))));
  set constraints all immediate; set constraints all deferred;
  ts := (r->>'updated_at')::timestamptz;
  assert (select count(*) from public.product_materials where product_id = pid) = 1, 'T5';
  res := res || 'T5 PASS; ';

  -- T6
  r := public.save_product_definition(pid, ts, jsonb_build_object('colors', jsonb_build_array(
        jsonb_build_object('id',cid,'name','أحمر/أسود','components', jsonb_build_array(
          jsonb_build_object('color_id',red,'percentage',70,'is_primary',true),
          jsonb_build_object('color_id',blk,'percentage',30))))));
  set constraints all immediate; set constraints all deferred;
  ts := (r->>'updated_at')::timestamptz;
  assert (select percentage from public.product_color_components where product_color_id=cid and color_id=red) = 70, 'T6';
  res := res || 'T6 PASS; ';

  -- T6b: مكونات مجموعها 70 يجب أن تُرفض عند فرض التقييم
  begin
    perform public.save_product_definition(pid, ts, jsonb_build_object('colors', jsonb_build_array(
        jsonb_build_object('id',cid,'components', jsonb_build_array(
          jsonb_build_object('color_id',red,'percentage',50,'is_primary',true),
          jsonb_build_object('color_id',blk,'percentage',20))))));
    set constraints all immediate;
    raise exception 'T6b FAIL: قُبل مجموع 70';
  exception when others then
    if sqlerrm like 'T6b FAIL%' then raise; end if;
  end;
  set constraints all deferred;
  res := res || 'T6b PASS; ';

  -- T7
  r := public.save_product_definition(pid, ts, jsonb_build_object('sizes', jsonb_build_array(jsonb_build_object('size_id',sz))));
  ts := (r->>'updated_at')::timestamptz;
  insert into public.product_variants(product_id, sku, variant_name, size_id)
    values (pid, 'T43-SKU-'||pid, 'T43 متغير', sz);
  assert (select variant_key from public.product_variants where product_id = pid) is not null, 'V2';
  begin
    perform public.save_product_definition(pid, ts, jsonb_build_object('sizes','[]'::jsonb));
    raise exception 'T7 FAIL a';
  exception when others then
    if sqlerrm like 'T7 FAIL%' then raise; end if;
    if sqlstate <> '23503' then raise exception 'T7 FAIL: % %', sqlstate, sqlerrm; end if;
  end;
  assert (select count(*) from public.product_sizes where product_id = pid) = 1, 'T7 size kept';
  res := res || 'T7 PASS (23503);';

  raise exception 'SUPPLEMENTAL_ALL_PASS: %', res;
end $$;

rollback;
