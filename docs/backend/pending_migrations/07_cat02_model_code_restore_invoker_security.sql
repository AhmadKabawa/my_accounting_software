-- Restore the established SECURITY INVOKER contract for CAT-02 write RPCs.
-- Only the isolated counter/preview helpers remain SECURITY DEFINER; they enforce
-- catalog.manage, have an empty search_path, and expose no counter-table grants.
begin;

drop function public.create_product_draft(jsonb,jsonb,bigint[],boolean,boolean);
alter function public.create_product_draft_before_model_code(jsonb,jsonb,bigint[],boolean,boolean)
  rename to create_product_draft;

drop function public.save_product_definition(bigint,timestamptz,jsonb);
alter function public.save_product_definition_before_model_code(bigint,timestamptz,jsonb)
  rename to save_product_definition;

CREATE OR REPLACE FUNCTION public.create_product_draft(p_header jsonb, p_categories jsonb DEFAULT '[]'::jsonb, p_gender_ids bigint[] DEFAULT '{}'::bigint[], p_copy_size_groups boolean DEFAULT true, p_copy_sizes boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY INVOKER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_k      text;
  v_id     bigint;
  v_slug   text;
  v_type   bigint;
  v_upd    timestamptz;
  v_n      int;
  v_ncat   int := 0;
  v_ngen   int := 0;
  v_nsg    int := 0;
  v_nsz    int := 0;
  v_def_sg bigint;
  v_model_code text;
  v_brand_id bigint;
  v_generate_model_code boolean;
  v_constraint text;
  v_genders bigint[] := coalesce(p_gender_ids, '{}'::bigint[]);
begin
  perform erp.require_perm(array['catalog.manage']);

  if p_header is null or jsonb_typeof(p_header) <> 'object' then
    perform erp.raise_err('ERP22','INVALID_STATE','رأس المنتج غير صالح','header must be a json object');
  end if;
  if p_header ? 'status' then
    perform erp.raise_err('ERP29','PRODUCT_MUST_START_DRAFT','يُنشأ المنتج مسودة أولاً ثم تُحفظ خصائصه ثم يُنشر','header.status not allowed');
  end if;
  for v_k in select jsonb_object_keys(p_header) loop
    if v_k <> all (array['name','slug','product_type_id','brand_id','origin_country_id','authenticity_status','description','model_code','generate_model_code']) then
      perform erp.raise_err('ERP22','INVALID_STATE','حقل غير مسموح في رأس المنتج','unknown header key: '||v_k);
    end if;
  end loop;
  if coalesce(p_header->>'name','') = '' or coalesce(p_header->>'slug','') = ''
     or (p_header->>'product_type_id') is null then
    perform erp.raise_err('ERP22','INVALID_STATE','الاسم والمعرّف ونوع المنتج مطلوبة','name/slug/product_type_id required');
  end if;
  if p_categories is null or jsonb_typeof(p_categories) <> 'array' then
    perform erp.raise_err('ERP22','INVALID_STATE','قائمة التصنيفات غير صالحة','categories must be a json array');
  end if;
  select count(*) into v_n from jsonb_array_elements(p_categories) x
    where coalesce((x->>'is_primary')::boolean, false);
  if v_n > 1 then
    perform erp.raise_err('ERP22','INVALID_STATE','أكثر من تصنيف أساسي واحد','categories.is_primary>1');
  end if;

  -- 1) المنتج: الحالة الافتراضية draft من القاعدة (لا تُمرَّر)
  v_generate_model_code := coalesce((p_header->>'generate_model_code')::boolean, false);
  v_brand_id := nullif(p_header->>'brand_id', '')::bigint;

  if v_generate_model_code then
    loop
      v_model_code := erp.next_product_model_code(v_brand_id);
      begin
        insert into public.products(name, slug, product_type_id, brand_id, origin_country_id,
                                    authenticity_status, description, model_code)
        values (p_header->>'name', p_header->>'slug', (p_header->>'product_type_id')::bigint,
                v_brand_id, (p_header->>'origin_country_id')::bigint,
                coalesce(p_header->>'authenticity_status','unknown'),
                p_header->>'description', v_model_code)
        returning id, slug, product_type_id, updated_at
          into v_id, v_slug, v_type, v_upd;
        exit;
      exception when unique_violation then
        get stacked diagnostics v_constraint = constraint_name;
        if v_constraint = 'ux_products_model_code' then
          continue;
        end if;
        raise;
      end;
    end loop;
  else
    v_model_code := nullif(btrim(p_header->>'model_code'), '');
    insert into public.products(name, slug, product_type_id, brand_id, origin_country_id,
                                authenticity_status, description, model_code)
    values (p_header->>'name', p_header->>'slug', (p_header->>'product_type_id')::bigint,
            v_brand_id, (p_header->>'origin_country_id')::bigint,
            coalesce(p_header->>'authenticity_status','unknown'),
            p_header->>'description', v_model_code)
    returning id, slug, product_type_id, updated_at
      into v_id, v_slug, v_type, v_upd;
  end if;

  -- 2) التصنيفات
  insert into public.product_categories(product_id, category_id, is_primary)
    select v_id, (x->>'category_id')::bigint, coalesce((x->>'is_primary')::boolean, false)
    from jsonb_array_elements(p_categories) x;
  get diagnostics v_ncat = row_count;

  -- 3) الأجناس
  insert into public.product_genders(product_id, gender_id)
    select v_id, g from (select distinct unnest(v_genders) g) s;
  get diagnostics v_ngen = row_count;

  -- 4) نسخ مجموعات مقاسات النوع: الصفوف العامة (بلا جنس) + صفوف الأجناس المختارة
  if coalesce(p_copy_size_groups, true) then
    select t.size_group_id into v_def_sg
      from public.product_type_size_groups t
     where t.product_type_id = v_type and t.is_default
       and (t.gender_id is null or t.gender_id = any(v_genders))
     order by (t.gender_id is not null) desc, t.sort_order, t.id
     limit 1;

    insert into public.product_size_groups(product_id, size_group_id, is_default, sort_order)
      select v_id, t.size_group_id, (t.size_group_id = v_def_sg), min(t.sort_order)
        from public.product_type_size_groups t
       where t.product_type_id = v_type
         and (t.gender_id is null or t.gender_id = any(v_genders))
       group by t.size_group_id;
    get diagnostics v_nsg = row_count;

    -- 5) نسخ كل مقاسات تلك المجموعات (اختياري؛ الافتراضي false لأن المالك يختار بعض المقاسات فقط)
    if coalesce(p_copy_sizes, false) then
      insert into public.product_sizes(product_id, size_id, is_additional, sort_order)
        select v_id, s.id, false, coalesce(s.sort_order, 0)
          from public.sizes s
         where s.is_active
           and s.size_group_id in (select size_group_id from public.product_size_groups where product_id = v_id);
      get diagnostics v_nsz = row_count;
    end if;
  end if;

  return jsonb_build_object('product_id', v_id, 'slug', v_slug, 'updated_at', v_upd,
                            'categories', v_ncat, 'genders', v_ngen,
                            'size_groups', v_nsg, 'sizes', v_nsz, 'model_code', v_model_code);
end
$function$


CREATE OR REPLACE FUNCTION public.save_product_definition(p_product_id bigint, p_expected_updated_at timestamp with time zone, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY INVOKER
 SET search_path TO 'public', 'pg_temp'
AS $function$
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
  v_model_code text;
  v_brand_id bigint;
  v_generate_model_code boolean;
  v_constraint text;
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
    v_generate_model_code := coalesce((v_h->>'generate_model_code')::boolean, false);
    if v_generate_model_code then
      if v_h ? 'brand_id' then
        v_brand_id := nullif(v_h->>'brand_id', '')::bigint;
      else
        select p.brand_id into v_brand_id
          from public.products p
         where p.id = p_product_id;
      end if;

      loop
        v_model_code := erp.next_product_model_code(v_brand_id);
        v_h := (v_h - 'generate_model_code'::text - 'model_code'::text)
          || jsonb_build_object('model_code', v_model_code);
        begin
          update public.products set
            name                = case when v_h ? 'name'                then v_h->>'name' else name end,
            slug                = case when v_h ? 'slug'                then v_h->>'slug' else slug end,
            product_type_id     = case when v_h ? 'product_type_id'     then (v_h->>'product_type_id')::bigint else product_type_id end,
            brand_id            = case when v_h ? 'brand_id'            then (v_h->>'brand_id')::bigint else brand_id end,
            origin_country_id   = case when v_h ? 'origin_country_id'   then (v_h->>'origin_country_id')::bigint else origin_country_id end,
            authenticity_status = case when v_h ? 'authenticity_status' then v_h->>'authenticity_status' else authenticity_status end,
            description         = case when v_h ? 'description'         then v_h->>'description' else description end,
            model_code          = v_model_code
          where id = p_product_id;
          exit;
        exception when unique_violation then
          get stacked diagnostics v_constraint = constraint_name;
          if v_constraint = 'ux_products_model_code' then
            continue;
          end if;
          raise;
        end;
      end loop;
    else
      v_h := v_h - 'generate_model_code'::text;
      if v_h ? 'model_code' then
        v_h := (v_h - 'model_code'::text)
          || jsonb_build_object('model_code', nullif(btrim(v_h->>'model_code'), ''));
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
    end if;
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

  select p.model_code into v_model_code
    from public.products p where p.id = p_product_id;
  return jsonb_build_object('product_id', p_product_id, 'updated_at', v_new,
                            'color_id_map', v_map, 'applied', to_jsonb(v_applied),
                            'model_code', v_model_code);
end
$function$


create or replace function public.suggest_product_model_code(p_brand_id bigint)
returns jsonb
language plpgsql
security invoker
set search_path = ''
as $$
begin
  perform erp.require_perm(array['catalog.manage']);
  return jsonb_build_object('model_code', erp.preview_product_model_code(p_brand_id));
end;
$$;

revoke all on function public.suggest_product_model_code(bigint) from public, anon;
grant execute on function public.suggest_product_model_code(bigint) to authenticated, service_role;
grant execute on function erp.next_product_model_code(bigint) to authenticated, service_role;
grant execute on function erp.preview_product_model_code(bigint) to authenticated, service_role;
grant execute on function public.create_product_draft(jsonb,jsonb,bigint[],boolean,boolean)
  to authenticated, service_role;
grant execute on function public.save_product_definition(bigint,timestamptz,jsonb)
  to authenticated, service_role;

commit;
