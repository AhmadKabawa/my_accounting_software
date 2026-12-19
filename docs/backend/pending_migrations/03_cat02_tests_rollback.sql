-- =====================================================================
-- 03_cat02_tests_rollback.sql   (DEV-03 / B-42 + جزء من B-47: V2, V3, V4, V13)   — v1 بعد المراجعة
-- يُنفَّذ بعد 01 و02. ينتهي بـ ROLLBACK فلا يترك أثراً (seed 02 يبقى لأنه مُلتزَم قبلاً).
--
-- ما تغيّر عن v0 (وسببه):
--  1) now() ثابتة طوال المعاملة، والسكربت كله معاملة واحدة. لذلك كان v0 يفشل في T1
--     (assert ts > ts0) ولا يُنتج تعارضاً في T2 (ts0 = الحالي). الآن: T1 لا يشترط تقدّم الزمن،
--     وT2 يستعمل رمزاً قديماً مصنوعاً (ts - 1 second).
--  2) لا حاجة لاستبدال <SUPER_ADMIN_UUID>: يُلتقط تلقائياً من user_roles قبل تبديل الدور.
--     (غيّر الاستعلام إن أردت مستخدماً محدداً.)
--  3) T2b: مقارنة الميلي ثانية (رمز مقصوص إلى ms يجب أن يُقبل).
--  4) T8: قسم غير معروف => ERP22. T9: header.status => ERP22.
-- النتيجة: رسائل NOTICE "PASS" لكل اختبار، وأي فشل يوقف السكربت برسالة واضحة.
-- غير مغطّى هنا عمداً: ERP16 (يحتاج مستخدماً بلا catalog.manage)، وكل اختبارات REST/JWT (B-44/B-47)،
-- وحالة descriptive.materials = [] (سلوك check_materials_total غير معروف قبل D3).
-- ملاحظة: هذا اختبار على مستوى SQL بدور authenticated؛ لا يغني عن اختبار REST/JWT لاحقاً.
-- =====================================================================
begin;

-- التقاط مستخدم SUPER_ADMIN قبل تبديل الدور (authenticated لا يقرأ user_roles للآخرين)
select set_config('test.uid',
  coalesce((select ur.user_id::text
              from public.user_roles ur join public.roles r on r.id = ur.role_id
             where r.code = 'SUPER_ADMIN' order by ur.id limit 1), ''), true);
do $$ begin
  if coalesce(current_setting('test.uid', true), '') = '' then
    raise exception 'لا يوجد مستخدم بدور SUPER_ADMIN في user_roles — حدّد uuid يدوياً في هذا السكربت';
  end if;
end $$;

set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', current_setting('test.uid'), 'role', 'authenticated')::text, true);

do $$
declare
  pid bigint; ts timestamptz; ts0 timestamptz; r jsonb;
  t_type bigint; red bigint; blk bigint; m1 bigint; m2 bigint;
  cat1 bigint; cat2 bigint; sz bigint; cid bigint;
begin
  select id into t_type from public.product_types where code='T43_TYPE';
  select id into red  from public.colors    where code='T43_RED';
  select id into blk  from public.colors    where code='T43_BLACK';
  select id into m1   from public.materials where code='T43_COTTON';
  select id into m2   from public.materials where code='T43_POLY';
  select id into cat1 from public.categories where slug='t43-cat-1';
  select id into cat2 from public.categories where slug='t43-cat-2';
  select id into sz   from public.sizes where code='T43_SG_M_M';
  assert t_type is not null and red is not null and m1 is not null and cat1 is not null and sz is not null,
         'SEED MISSING: شغّل 02 أولاً';

  insert into public.products(name, slug, product_type_id)
    values ('T43 اختبار', 't43-test-'||floor(random()*1000000)::int, t_type)
    returning id, updated_at into pid, ts;
  ts0 := ts;

  -- T1: نجاح شامل: رأس + تصنيف + لون مركّب 60/40 جديد + خامات 60/40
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
  ts  := (r->>'updated_at')::timestamptz;
  cid := (r->'color_id_map'->>'n1')::bigint;
  assert ts is not null and ts >= ts0, 'T1: updated_at غير صالح';   -- >= لأن now() ثابتة داخل المعاملة
  assert cid is not null, 'T1: لم يُرجع color_id_map';
  assert (select name from public.products where id = pid) = 'T43 معدّل', 'T1: الرأس لم يُحدَّث';
  assert (select count(*) from public.product_color_components where product_color_id = cid) = 2, 'T1: مكونات اللون';
  assert (select count(*) from public.product_materials where product_id = pid) = 2, 'T1: الخامات';
  raise notice 'T1 PASS (V3/V4 إدخال جماعي)';

  -- T2: تعارض updated_at (رمز قديم مصنوع) => ERP30
  begin
    perform public.save_product_definition(pid, ts - interval '1 second', '{}'::jsonb);
    raise exception 'T2 FAIL: لم يُرفع تعارض';
  exception when others then
    if sqlstate = 'P0001' and sqlerrm like 'T2 FAIL%' then raise; end if;
    if sqlstate <> 'ERP30' then raise exception 'T2 FAIL: متوقع ERP30 وجاء % %', sqlstate, sqlerrm; end if;
  end;
  begin
    perform public.save_product_definition(pid, null, '{}'::jsonb);
    raise exception 'T2 FAIL: رمز null قُبل';
  exception when others then
    if sqlstate = 'P0001' and sqlerrm like 'T2 FAIL%' then raise; end if;
    if sqlstate <> 'ERP30' then raise exception 'T2 FAIL: (null) متوقع ERP30 وجاء % %', sqlstate, sqlerrm; end if;
  end;
  raise notice 'T2 PASS (ERP30)';

  -- T2b: رمز مقصوص إلى ميلي ثانية (عميل JS) يجب أن يُقبل
  r  := public.save_product_definition(pid, date_trunc('milliseconds', ts), '{}'::jsonb);
  ts := (r->>'updated_at')::timestamptz;
  raise notice 'T2b PASS (مقارنة ميلي ثانية)';

  -- T8: قسم غير معروف => ERP22 (لا تجاهل صامت)
  begin
    perform public.save_product_definition(pid, ts, jsonb_build_object('color', '[]'::jsonb));
    raise exception 'T8 FAIL: قُبل قسم غير معروف';
  exception when others then
    if sqlstate = 'P0001' and sqlerrm like 'T8 FAIL%' then raise; end if;
    if sqlstate <> 'ERP22' then raise exception 'T8 FAIL: متوقع ERP22 وجاء % %', sqlstate, sqlerrm; end if;
  end;
  raise notice 'T8 PASS (قسم غير معروف)';

  -- T9: header.status ممنوع => ERP22
  begin
    perform public.save_product_definition(pid, ts, jsonb_build_object(
      'header', jsonb_build_object('status','published')));
    raise exception 'T9 FAIL: قُبل header.status';
  exception when others then
    if sqlstate = 'P0001' and sqlerrm like 'T9 FAIL%' then raise; end if;
    if sqlstate <> 'ERP22' then raise exception 'T9 FAIL: متوقع ERP22 وجاء % %', sqlstate, sqlerrm; end if;
  end;
  assert (select status from public.products where id = pid) = 'draft', 'T9: الحالة تغيّرت';
  raise notice 'T9 PASS (منع status)';

  -- T3: ذرية — قسم صالح (حذف التصنيفات) ثم قسم فاشل (attribute غير موجود) => rollback كامل
  begin
    perform public.save_product_definition(pid, ts, jsonb_build_object(
      'categories', '[]'::jsonb,
      'attributes', jsonb_build_array(jsonb_build_object('attribute_id',-1,'value_text','x'))));
    raise exception 'T3 FAIL: كان يجب أن يفشل';
  exception when others then
    if sqlstate = 'P0001' and sqlerrm like 'T3 FAIL%' then raise; end if;
  end;
  assert (select count(*) from public.product_categories where product_id = pid) = 1, 'T3: التصنيف حُذف جزئياً (لا ذرية)';
  assert (select updated_at from public.products where id = pid) = ts, 'T3: updated_at تغيّر رغم الفشل';
  raise notice 'T3 PASS (ذرية/rollback)';

  -- T4: خامات مجموعها 80 => يجب أن يرفضها الـ trigger ويبقى 60/40
  begin
    perform public.save_product_definition(pid, ts, jsonb_build_object('descriptive',
      jsonb_build_object('materials', jsonb_build_array(
        jsonb_build_object('material_id',m1,'percentage',50,'is_primary',true),
        jsonb_build_object('material_id',m2,'percentage',30)))));
    raise exception 'T4 FAIL: قُبل مجموع 80';
  exception when others then
    if sqlstate = 'P0001' and sqlerrm like 'T4 FAIL%' then raise; end if;
  end;
  assert (select sum(percentage) from public.product_materials where product_id = pid) = 100, 'T4: تغيّرت الخامات';
  raise notice 'T4 PASS (رفض مجموع خاطئ)';

  -- T5: استبدال صالح يحذف خامة قديمة ويبقى المجموع 100 (حالة نهائية صحيحة)
  r  := public.save_product_definition(pid, ts, jsonb_build_object('descriptive',
          jsonb_build_object('materials', jsonb_build_array(
            jsonb_build_object('material_id',m1,'percentage',100,'is_primary',true)))));
  ts := (r->>'updated_at')::timestamptz;
  assert (select count(*) from public.product_materials where product_id = pid) = 1, 'T5: الاستبدال لم يحذف الزائد';
  raise notice 'T5 PASS (استبدال خامات بحالة نهائية صحيحة)';

  -- T6: لون مركّب — استبدال المكونات 60/40 إلى 70/30 دون حالة وسيطة مرفوضة
  r  := public.save_product_definition(pid, ts, jsonb_build_object('colors', jsonb_build_array(
          jsonb_build_object('id',cid,'name','أحمر/أسود','components', jsonb_build_array(
            jsonb_build_object('color_id',red,'percentage',70,'is_primary',true),
            jsonb_build_object('color_id',blk,'percentage',30))))));
  ts := (r->>'updated_at')::timestamptz;
  assert (select percentage from public.product_color_components where product_color_id=cid and color_id=red) = 70, 'T6: النسبة';
  raise notice 'T6 PASS (V3 استبدال مكونات)';

  -- T7: V2 + V13 — متغير بلا variant_key يمر بالـ trigger، ثم حذف المقاس المستخدم => 23503 بلا تغيير جزئي
  r  := public.save_product_definition(pid, ts, jsonb_build_object('sizes',
          jsonb_build_array(jsonb_build_object('size_id',sz))));
  ts := (r->>'updated_at')::timestamptz;
  insert into public.product_variants(product_id, sku, variant_name, size_id)
    values (pid, 'T43-SKU-'||pid, 'T43 متغير', sz);
  assert (select variant_key from public.product_variants where product_id = pid) is not null, 'V2: variant_key فارغ';
  begin
    perform public.save_product_definition(pid, ts, jsonb_build_object('sizes','[]'::jsonb));
    raise exception 'T7 FAIL: حُذف مقاس مستخدم';
  exception when others then
    if sqlstate = 'P0001' and sqlerrm like 'T7 FAIL%' then raise; end if;
    if sqlstate <> '23503' then raise exception 'T7 FAIL: متوقع 23503 وجاء % %', sqlstate, sqlerrm; end if;
  end;
  assert (select count(*) from public.product_sizes where product_id = pid) = 1, 'T7: المقاس حُذف';
  raise notice 'T7 PASS (V2 + V13)';

  raise notice '=== ALL PASS ===';
end $$;

rollback;
