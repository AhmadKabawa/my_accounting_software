-- CAT-02 attribute ownership and product-type change cleanup.
-- Based on the current live save_product_definition RPC (including Model Code support).
-- Apply through the approved migration path after review.
begin;

create or replace function erp.product_attribute_value_guard()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  a public.attributes;
  v_kind text;
  v_set bigint;
  v_opt_active boolean;
  v_product_type_id bigint;
begin
  select * into a from public.attributes where id = new.attribute_id;
  if a.id is null then
    perform erp.raise_err('ERP27','ATTRIBUTE_VALUE_INVALID','الخاصية غير موجودة');
  end if;

  if not a.is_active and
     (tg_op = 'INSERT' or new.attribute_id is distinct from old.attribute_id or new.product_id is distinct from old.product_id) then
    perform erp.raise_err(
      'ERP27','ATTRIBUTE_VALUE_INVALID',
      'الخاصية معطّلة ولا يمكن إسناد قيمة لها',
      format('attribute=%s', a.code)
    );
  end if;

  if tg_op = 'INSERT' or new.attribute_id is distinct from old.attribute_id or new.product_id is distinct from old.product_id then
    select p.product_type_id into v_product_type_id
      from public.products p
     where p.id = new.product_id;

    if not exists (
      select 1
        from public.product_type_attributes pta
       where pta.product_type_id = v_product_type_id
         and pta.attribute_id = new.attribute_id
    ) then
      perform erp.raise_err(
        'ERP27','ATTRIBUTE_VALUE_INVALID',
        'الخاصية لا تتبع نوع المنتج',
        format(
          'attribute=%s;product_type=%s;product_id=%s',
          a.code,
          coalesce(v_product_type_id::text, 'null'),
          new.product_id
        )
      );
    end if;
  end if;

  v_kind := case
    when new.value_text    is not null then 'text'
    when new.value_number  is not null then 'number'
    when new.value_boolean is not null then 'boolean'
    when new.value_date    is not null then 'date'
    when new.value_json    is not null then 'json'
    when new.option_id     is not null then 'option'
  end;

  if v_kind is distinct from a.data_type::text then
    perform erp.raise_err(
      'ERP27','ATTRIBUTE_VALUE_INVALID',
      format('نوع القيمة لا يطابق نوع الخاصية (%s)', a.data_type),
      format('attribute=%s;given=%s', a.code, v_kind)
    );
  end if;

  if v_kind = 'option' then
    select o.option_set_id, o.is_active
      into v_set, v_opt_active
      from public.options o
     where o.id = new.option_id;

    if v_set is distinct from a.option_set_id then
      perform erp.raise_err(
        'ERP27','ATTRIBUTE_VALUE_INVALID',
        'الخيار لا ينتمي لمجموعة الخيارات المرتبطة بهذه الخاصية',
        format('attribute=%s', a.code)
      );
    end if;

    if not coalesce(v_opt_active, false) and
       (tg_op = 'INSERT' or new.option_id is distinct from old.option_id) then
      perform erp.raise_err(
        'ERP27','ATTRIBUTE_VALUE_INVALID','الخيار معطّل',
        format('option_id=%s', new.option_id)
      );
    end if;
  end if;

  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.save_product_definition(p_product_id bigint, p_expected_updated_at timestamp with time zone, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_cur     timestamptz;
  v_old_product_type_id bigint;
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
  select updated_at, product_type_id into v_cur, v_old_product_type_id
    from public.products where id = p_product_id for update;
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
    -- On type changes, retain only values assigned to the new type.
    -- This runs in the same save transaction before an optional attributes payload.
    if v_h ? 'product_type_id'
       and (v_h->>'product_type_id')::bigint is distinct from v_old_product_type_id then
      delete from public.product_attribute_values pav
       where pav.product_id = p_product_id
         and not exists (
           select 1
             from public.product_type_attributes pta
            where pta.product_type_id = (v_h->>'product_type_id')::bigint
              and pta.attribute_id = pav.attribute_id
         );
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
;

commit;
