-- =====================================================================
-- 01_cat02_save_product_definition.sql   (DEV-03 / B-42 + ERP30)   — v1 بعد المراجعة
-- الحالة: مكتوب — لم يُطبَّق ولم يُتحقَّق. طبّقها على فرع/نسخة اختبار فقط، وبعد نتائج 00.
--
-- ما تغيّر عن v0 (وسببه):
--  1) مقارنة رمز التزامن بدقة ميلي ثانية (date_trunc('milliseconds')) على الطرفين:
--     Dart على الويب (JS Date) لا يحمل ميكروثانية، فكانت المقارنة الحرفية ستعطي ERP30 كاذباً.
--  2) رفض المفاتيح العليا غير المعروفة في p_payload (ERP22): خطأ إملائي مثل 'color' بدل 'colors'
--     كان سيُتجاهل بصمت فيضيع الحفظ.
--  3) رفض header.status وheader.variant_key (ERP22): العقد يمنع إرسالهما؛ النشر عبر مسار منفصل (ERP28/29).
--  4) array_append بدل (text[] || 'literal') لتفادي غموض حلّ العامل.
--  5) حذف الخامات بـ NOT EXISTS بدل NOT IN (NULL يعطّل NOT IN).
--  6) فحص مسبق لوجود erp.require_perm وerp.raise_err، وNOTIFY لإعادة تحميل مخطط PostgREST.
--
-- افتراضات يجب أن تؤكدها نتائج 00_diagnostics (D2/D3/D11):
--  A1. triggers نسب مكونات الألوان والخامات تُقيَّم بعد انتهاء الجملة
--      (AFTER، صفّي أو جملة، غير مؤجلة أو مؤجلة — كلاهما يرى الحالة النهائية). لذلك يُستبدل
--      كل مجموعة نسب بجملة واحدة (upsert + حذف الزائد في WITH واحد).
--  A2. تعديل is_primary وحده لا يغيّر مجموع النسب فلا يرفضه الـ trigger.
--  A3. erp.raise_err(code, key, msg, detail) و erp.require_perm(text[]) كما في DATA_MODEL §10.2.
--  A4. erp.set_updated_at تضبط updated_at = now() قبل كل UPDATE على products (D3).
-- ملاحظات سلوكية معروفة (ليست أخطاء):
--  - مصفوفة descriptive.materials الفارغة تحذف كل الخامات؛ قد يرفضها check_materials_total
--    (مجموع 0 ≠ 100) — يحدده D3. لا يوجد اختبار لهذه الحالة عمداً.
--  - رمز التزامن يغطي رأس المنتج وما يمر عبر هذه الدالة فقط؛ تعديل أبناء مباشر (PATCH)
--    لا يرفع products.updated_at.
--  - تبديل اسمي لونين بين صفّين في حمولة واحدة قد يصطدم بـ UNIQUE(product_id, name) مؤقتاً (23505).
--
-- عقد الحمولة p_payload (كل قسم اختياري؛ القسم المرسل = الحالة المرغوبة الكاملة له):
-- {
--  "header":      {name, slug, product_type_id, brand_id, origin_country_id,
--                  authenticity_status, description, model_code}   -- لا status ولا variant_key
--  "categories":  [{category_id, is_primary}],
--  "genders":     [gender_id, ...],
--  "size_groups": [{size_group_id, is_default, sort_order}],
--  "sizes":       [{size_id, is_additional, sort_order}],
--  "colors":      [{id | temp_id, name, sort_order,
--                   components:[{color_id, part_name, percentage, is_primary, sort_order}]}],
--  "descriptive": {sports:[id], age_groups:[id], seasons:[id], collections:[id], tags:[id],
--                  materials:[{material_id, percentage, is_primary}],
--                  fabrics:[{fabric_type_id, is_primary, notes}],
--                  care_instructions:[{care_instruction_id, sort_order, notes}]},
--  "attributes":  [{attribute_id, value_text|value_number|value_boolean|value_date|value_json|option_id}],
--  "option_values":[{option_set_id, option_id, sort_order}]
-- }
-- الإرجاع: {product_id, updated_at, color_id_map:{temp_id:id}, applied:[...]}
-- الأخطاء: ERP16 صلاحية · ERP22 حمولة/ملكية غير صالحة · ERP30 تعارض updated_at
--          · تمرير 23505/23503/23514 وERP27/28 من الـ triggers كما هي.
-- =====================================================================
begin;

-- 0) فحص المتطلبات المسبقة
do $$
begin
  if to_regprocedure('erp.require_perm(text[])') is null
     or to_regprocedure('erp.raise_err(text,text,text,text)') is null then
    raise exception 'DEV-03/01: erp.require_perm أو erp.raise_err غير موجودة بالتوقيع المتوقع — راجع D3/D11';
  end if;
end $$;

-- 1) رمز التعارض الجديد (يُسجَّل أيضاً في A2/A4 وErpErrorKeys والترجمة عند Flutter)
insert into public.error_codes(code, key, description_ar)
values ('ERP30', 'PRODUCT_VERSION_CONFLICT',
        'عُدّل المنتج من جهة أخرى بعد تحميله؛ أعد التحميل قبل الحفظ')
on conflict do nothing;

-- 2) مساعدات (schema erp، INVOKER: تحترم RLS للمستدعي)
create or replace function erp.jsonb_ids(j jsonb)
returns bigint[] language sql immutable
set search_path = pg_temp as $$
  select coalesce(
    array(select e::bigint from jsonb_array_elements_text(coalesce(j, '[]'::jsonb)) e),
    '{}'::bigint[])
$$;

create or replace function erp.sync_product_links(p_table text, p_product bigint, p_ids bigint[])
returns void language plpgsql security invoker
set search_path = public, pg_temp as $$
declare v_col text;
begin
  v_col := case p_table
    when 'product_genders'     then 'gender_id'
    when 'product_sports'      then 'sport_id'
    when 'product_age_groups'  then 'age_group_id'
    when 'product_seasons'     then 'season_id'
    when 'product_collections' then 'collection_id'
    when 'product_tags'        then 'tag_id'
    else null end;
  if v_col is null then
    raise exception 'sync_product_links: unsupported table %', p_table;
  end if;
  execute format('delete from public.%I where product_id = $1 and %I <> all($2)', p_table, v_col)
    using p_product, p_ids;
  execute format('insert into public.%I(product_id, %I) select $1, x from unnest($2) as x on conflict do nothing',
                 p_table, v_col)
    using p_product, p_ids;
end $$;

-- 3) الدالة الرئيسية
create or replace function public.save_product_definition(
  p_product_id          bigint,
  p_expected_updated_at timestamptz,
  p_payload             jsonb)
returns jsonb
language plpgsql
security invoker
set search_path = public, pg_temp
as $$
declare
  v_cur     timestamptz;
  v_new     timestamptz;
  v_h       jsonb;
  v_d       jsonb;
  v_c       jsonb;
  v_pcid    bigint;
  v_map     jsonb := '{}'::jsonb;
  v_applied text[] := '{}';
  v_n       bigint;
  v_k       text;
begin
  perform erp.require_perm(array['catalog.manage']);

  if p_payload is null or jsonb_typeof(p_payload) <> 'object' then
    perform erp.raise_err('ERP22','INVALID_STATE','حمولة الحفظ غير صالحة','payload must be a json object');
  end if;

  -- مفاتيح عليا غير معروفة => رفض (لا تجاهل صامت)
  for v_k in select jsonb_object_keys(p_payload) loop
    if v_k <> all (array['header','categories','genders','size_groups','sizes',
                         'colors','descriptive','attributes','option_values']) then
      perform erp.raise_err('ERP22','INVALID_STATE','قسم غير معروف في حمولة الحفظ','unknown section: '||v_k);
    end if;
  end loop;

  -- قفل صف الرأس والتحقق من التزامن التفاؤلي
  select updated_at into v_cur from public.products where id = p_product_id for update;
  if not found then
    perform erp.raise_err('ERP22','INVALID_STATE','المنتج غير موجود أو غير متاح','product_id='||p_product_id);
  end if;
  -- المقارنة بدقة ميلي ثانية: عملاء JS/Flutter Web لا يحملون الميكروثانية.
  if p_expected_updated_at is null
     or date_trunc('milliseconds', v_cur)
        is distinct from date_trunc('milliseconds', p_expected_updated_at) then
    perform erp.raise_err('ERP30','PRODUCT_VERSION_CONFLICT',
      'عُدّل المنتج من جهة أخرى بعد تحميله؛ أعد التحميل قبل الحفظ',
      'current_updated_at='||v_cur::text);
  end if;

  -- ---------- header ----------
  if p_payload ? 'header' then
    v_h := p_payload->'header';
    if jsonb_typeof(v_h) <> 'object' then
      perform erp.raise_err('ERP22','INVALID_STATE','رأس المنتج غير صالح','header must be a json object');
    end if;
    if v_h ? 'status' or v_h ? 'variant_key' then
      perform erp.raise_err('ERP22','INVALID_STATE','لا يجوز تمرير status أو variant_key في الرأس','header.status/variant_key not allowed');
    end if;
    update public.products set
      name                = case when v_h ? 'name'                then v_h->>'name' else name end,
      slug                = case when v_h ? 'slug'                then v_h->>'slug' else slug end,
      product_type_id     = case when v_h ? 'product_type_id'     then (v_h->>'product_type_id')::bigint else product_type_id end,
      brand_id            = case when v_h ? 'brand_id'            then (v_h->>'brand_id')::bigint else brand_id end,
      origin_country_id   = case when v_h ? 'origin_country_id'   then (v_h->>'origin_country_id')::bigint else origin_country_id end,
      authenticity_status = case when v_h ? 'authenticity_status' then v_h->>'authenticity_status' else authenticity_status end,
      description         = case when v_h ? 'description'         then v_h->>'description' else description end,
      model_code          = case when v_h ? 'model_code'          then v_h->>'model_code' else model_code end
    where id = p_product_id;
    v_applied := array_append(v_applied, 'header');
  end if;

  -- ---------- categories ----------
  if p_payload ? 'categories' then
    select count(*) into v_n from jsonb_array_elements(p_payload->'categories') x
      where coalesce((x->>'is_primary')::boolean, false);
    if v_n > 1 then
      perform erp.raise_err('ERP22','INVALID_STATE','أكثر من تصنيف أساسي واحد','categories.is_primary>1');
    end if;
    -- تصفير الأساسي أولاً: ux_pc_one_primary فهرس فريد غير مؤجل
    update public.product_categories set is_primary = false
      where product_id = p_product_id and is_primary;
    delete from public.product_categories
      where product_id = p_product_id
        and category_id <> all (array(select (x->>'category_id')::bigint
                                      from jsonb_array_elements(p_payload->'categories') x));
    insert into public.product_categories(product_id, category_id, is_primary)
      select p_product_id, (x->>'category_id')::bigint, coalesce((x->>'is_primary')::boolean, false)
      from jsonb_array_elements(p_payload->'categories') x
      on conflict (product_id, category_id) do update set is_primary = excluded.is_primary;
    v_applied := array_append(v_applied, 'categories');
  end if;

  -- ---------- genders ----------
  if p_payload ? 'genders' then
    perform erp.sync_product_links('product_genders', p_product_id, erp.jsonb_ids(p_payload->'genders'));
    v_applied := array_append(v_applied, 'genders');
  end if;

  -- ---------- size_groups ----------
  if p_payload ? 'size_groups' then
    update public.product_size_groups set is_default = false
      where product_id = p_product_id and is_default;
    delete from public.product_size_groups
      where product_id = p_product_id
        and size_group_id <> all (array(select (x->>'size_group_id')::bigint
                                        from jsonb_array_elements(p_payload->'size_groups') x));
    insert into public.product_size_groups(product_id, size_group_id, is_default, sort_order)
      select p_product_id, (x->>'size_group_id')::bigint,
             coalesce((x->>'is_default')::boolean, false), coalesce((x->>'sort_order')::int, 0)
      from jsonb_array_elements(p_payload->'size_groups') x
      on conflict (product_id, size_group_id)
      do update set is_default = excluded.is_default, sort_order = excluded.sort_order;
    v_applied := array_append(v_applied, 'size_groups');
  end if;

  -- ---------- sizes (الحذف يمنعه FK المركّب إن وُجد متغير: يمر 23503) ----------
  if p_payload ? 'sizes' then
    delete from public.product_sizes
      where product_id = p_product_id
        and size_id <> all (array(select (x->>'size_id')::bigint
                                  from jsonb_array_elements(p_payload->'sizes') x));
    insert into public.product_sizes(product_id, size_id, is_additional, sort_order)
      select p_product_id, (x->>'size_id')::bigint,
             coalesce((x->>'is_additional')::boolean, false), coalesce((x->>'sort_order')::int, 0)
      from jsonb_array_elements(p_payload->'sizes') x
      on conflict (product_id, size_id)
      do update set is_additional = excluded.is_additional, sort_order = excluded.sort_order;
    v_applied := array_append(v_applied, 'sizes');
  end if;

  -- ---------- colors + components (حذف لون مستخدم في متغير يمر 23503) ----------
  if p_payload ? 'colors' then
    delete from public.product_colors
      where product_id = p_product_id
        and id <> all (array(select (x->>'id')::bigint
                             from jsonb_array_elements(p_payload->'colors') x
                             where x->>'id' is not null));
    for v_c in select value from jsonb_array_elements(p_payload->'colors') loop
      if v_c->>'id' is not null then
        v_pcid := (v_c->>'id')::bigint;
        update public.product_colors
           set name       = coalesce(v_c->>'name', name),
               sort_order = coalesce((v_c->>'sort_order')::int, sort_order)
         where id = v_pcid and product_id = p_product_id;
        if not found then
          perform erp.raise_err('ERP22','INVALID_STATE','لون لا يتبع هذا المنتج','product_color_id='||v_pcid);
        end if;
      else
        insert into public.product_colors(product_id, name, sort_order)
          values (p_product_id, v_c->>'name', coalesce((v_c->>'sort_order')::int, 0))
          returning id into v_pcid;
        if v_c->>'temp_id' is not null then
          v_map := v_map || jsonb_build_object(v_c->>'temp_id', v_pcid);
        end if;
      end if;

      if v_c ? 'components' then
        update public.product_color_components set is_primary = false
          where product_color_id = v_pcid and is_primary;
        with desired as (
          select (x->>'color_id')::bigint                         as color_id,
                 nullif(x->>'part_name','')                       as part_name,
                 coalesce((x->>'percentage')::numeric, 100)       as percentage,
                 coalesce((x->>'is_primary')::boolean, false)     as is_primary,
                 coalesce((x->>'sort_order')::int, 0)             as sort_order
          from jsonb_array_elements(v_c->'components') x),
        del as (
          delete from public.product_color_components pcc
           where pcc.product_color_id = v_pcid
             and not exists (select 1 from desired d
                              where d.color_id = pcc.color_id
                                and coalesce(d.part_name,'') = coalesce(pcc.part_name,''))
          returning 1),
        ins as (
          insert into public.product_color_components
                 (product_color_id, color_id, part_name, percentage, is_primary, sort_order)
          select v_pcid, color_id, part_name, percentage, is_primary, sort_order from desired
          on conflict (product_color_id, (coalesce(part_name,'')), color_id)
          do update set percentage = excluded.percentage,
                        is_primary = excluded.is_primary,
                        sort_order = excluded.sort_order
          returning 1)
        select (select count(*) from del) + (select count(*) from ins) into v_n;
      end if;
    end loop;
    v_applied := array_append(v_applied, 'colors');
  end if;

  -- ---------- descriptive ----------
  if p_payload ? 'descriptive' then
    v_d := p_payload->'descriptive';

    foreach v_k in array array['sports','age_groups','seasons','collections','tags'] loop
      if v_d ? v_k then
        perform erp.sync_product_links('product_'||v_k, p_product_id, erp.jsonb_ids(v_d->v_k));
      end if;
    end loop;

    if v_d ? 'materials' then
      update public.product_materials set is_primary = false
        where product_id = p_product_id and is_primary;
      with desired as (
        select (x->>'material_id')::bigint                    as material_id,
               (x->>'percentage')::numeric                    as percentage,
               coalesce((x->>'is_primary')::boolean, false)   as is_primary
        from jsonb_array_elements(v_d->'materials') x),
      del as (
        delete from public.product_materials pm
         where pm.product_id = p_product_id
           and not exists (select 1 from desired d where d.material_id = pm.material_id)
        returning 1),
      ins as (
        insert into public.product_materials(product_id, material_id, percentage, is_primary)
        select p_product_id, material_id, percentage, is_primary from desired
        on conflict (product_id, material_id)
        do update set percentage = excluded.percentage, is_primary = excluded.is_primary
        returning 1)
      select (select count(*) from del) + (select count(*) from ins) into v_n;
    end if;

    if v_d ? 'fabrics' then
      update public.product_fabrics set is_primary = false
        where product_id = p_product_id and is_primary;
      delete from public.product_fabrics
        where product_id = p_product_id
          and fabric_type_id <> all (array(select (x->>'fabric_type_id')::bigint
                                           from jsonb_array_elements(v_d->'fabrics') x));
      insert into public.product_fabrics(product_id, fabric_type_id, is_primary, notes)
        select p_product_id, (x->>'fabric_type_id')::bigint,
               coalesce((x->>'is_primary')::boolean, false), x->>'notes'
        from jsonb_array_elements(v_d->'fabrics') x
        on conflict (product_id, fabric_type_id)
        do update set is_primary = excluded.is_primary, notes = excluded.notes;
    end if;

    if v_d ? 'care_instructions' then
      delete from public.product_care_instructions
        where product_id = p_product_id
          and care_instruction_id <> all (array(select (x->>'care_instruction_id')::bigint
                                                from jsonb_array_elements(v_d->'care_instructions') x));
      insert into public.product_care_instructions(product_id, care_instruction_id, sort_order, notes)
        select p_product_id, (x->>'care_instruction_id')::bigint,
               coalesce((x->>'sort_order')::int, 0), x->>'notes'
        from jsonb_array_elements(v_d->'care_instructions') x
        on conflict (product_id, care_instruction_id)
        do update set sort_order = excluded.sort_order, notes = excluded.notes;
    end if;
    v_applied := array_append(v_applied, 'descriptive');
  end if;

  -- ---------- attributes ----------
  if p_payload ? 'attributes' then
    delete from public.product_attribute_values
      where product_id = p_product_id
        and attribute_id <> all (array(select (x->>'attribute_id')::bigint
                                       from jsonb_array_elements(p_payload->'attributes') x));
    insert into public.product_attribute_values
           (product_id, attribute_id, value_text, value_number, value_boolean, value_date, value_json, option_id)
      select p_product_id, (x->>'attribute_id')::bigint,
             x->>'value_text', (x->>'value_number')::numeric, (x->>'value_boolean')::boolean,
             (x->>'value_date')::date, nullif(x->'value_json', 'null'::jsonb), (x->>'option_id')::bigint
      from jsonb_array_elements(p_payload->'attributes') x
      on conflict (product_id, attribute_id) do update set
        value_text = excluded.value_text,       value_number  = excluded.value_number,
        value_boolean = excluded.value_boolean, value_date    = excluded.value_date,
        value_json = excluded.value_json,       option_id     = excluded.option_id;
    v_applied := array_append(v_applied, 'attributes');
  end if;

  if p_payload ? 'option_values' then
    with desired as (
      select (x->>'option_set_id')::bigint as option_set_id, (x->>'option_id')::bigint as option_id,
             coalesce((x->>'sort_order')::int, 0) as sort_order
      from jsonb_array_elements(p_payload->'option_values') x),
    del as (
      delete from public.product_option_values pov
       where pov.product_id = p_product_id
         and not exists (select 1 from desired d
                          where d.option_set_id = pov.option_set_id and d.option_id = pov.option_id)
      returning 1),
    ins as (
      insert into public.product_option_values(product_id, option_set_id, option_id, sort_order)
      select p_product_id, option_set_id, option_id, sort_order from desired
      on conflict (product_id, option_set_id, option_id) do update set sort_order = excluded.sort_order
      returning 1)
    select (select count(*) from del) + (select count(*) from ins) into v_n;
    v_applied := array_append(v_applied, 'option_values');
  end if;

  -- رفع رمز التزامن دائماً (حتى لو تغيّرت الأقسام الفرعية فقط)
  update public.products set updated_at = now()
    where id = p_product_id returning updated_at into v_new;

  return jsonb_build_object('product_id', p_product_id, 'updated_at', v_new,
                            'color_id_map', v_map, 'applied', to_jsonb(v_applied));
end
$$;

comment on function public.save_product_definition(bigint, timestamptz, jsonb) is
  'B-42: حفظ ذري لتعريف المنتج (CAT-02). SECURITY INVOKER؛ RLS وcatalog.manage يسريان. ERP30 عند تعارض updated_at (بدقة ميلي ثانية).';

-- 4) الصلاحيات: authenticated فقط
revoke all on function public.save_product_definition(bigint, timestamptz, jsonb) from public, anon;
grant execute on function public.save_product_definition(bigint, timestamptz, jsonb) to authenticated;
revoke all on function erp.sync_product_links(text, bigint, bigint[]) from public;
grant execute on function erp.sync_product_links(text, bigint, bigint[]) to authenticated;
revoke all on function erp.jsonb_ids(jsonb) from public;
grant execute on function erp.jsonb_ids(jsonb) to authenticated;

notify pgrst, 'reload schema';

commit;
