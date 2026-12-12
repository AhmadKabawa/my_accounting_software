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

-- Deliberately do not redefine save_product_definition here: deployed B-57 is newer.

commit;
