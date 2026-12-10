-- CAT-02: enforce product-type ownership for attribute values.
-- Migration artifact only: do not apply until reviewed and approved.
begin;

-- Extend the existing guard rather than creating a parallel pav trigger.
-- Keep SECURITY DEFINER and an empty search_path, matching the current guard.
create or replace function erp.product_attribute_value_guard()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  a public.attributes;
  v_kind text;
  v_set bigint;
  v_opt_active boolean;
  v_product_type_id bigint;
begin
  select * into a
    from public.attributes
   where id = new.attribute_id;

  if a.id is null then
    perform erp.raise_err('ERP27','ATTRIBUTE_VALUE_INVALID','الخاصية غير موجودة');
  end if;

  if not a.is_active and
     (tg_op = 'INSERT' or new.attribute_id is distinct from old.attribute_id) then
    perform erp.raise_err(
      'ERP27','ATTRIBUTE_VALUE_INVALID',
      'الخاصية معطّلة ولا يمكن إسناد قيمة لها',
      format('attribute=%s', a.code)
    );
  end if;

  select p.product_type_id into v_product_type_id
    from public.products p
   where p.id = new.product_id;

  if v_product_type_id is null or not exists (
    select 1
      from public.product_type_attributes pta
     where pta.product_type_id = v_product_type_id
       and pta.attribute_id = new.attribute_id
  ) then
    perform erp.raise_err(
      'ERP22','INVALID_STATE',
      'الخاصية لا تتبع نوع المنتج المحدد',
      format(
        'product_id=%s, product_type_id=%s, attribute_id=%s',
        new.product_id,
        coalesce(v_product_type_id::text, 'null'),
        new.attribute_id
      )
    );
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
$$;

-- A product type can be changed through direct table access as well as the
-- save RPC. Defer this check until transaction end: save_product_definition
-- updates products before replacing its attribute rows in the same transaction.
create or replace function public.guard_product_attribute_type_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $
declare
  v_product_type_id bigint;
begin
  select p.product_type_id into v_product_type_id
    from public.products p
   where p.id = new.id;
  if not found then return null; end if;

  if exists (
    select 1
      from public.product_attribute_values pav
     where pav.product_id = new.id
       and not exists (
         select 1
           from public.product_type_attributes pta
          where pta.product_type_id = v_product_type_id
            and pta.attribute_id = pav.attribute_id
       )
  ) then
    perform erp.raise_err(
      'ERP22','INVALID_STATE',
      'لا يمكن تغيير نوع المنتج قبل إزالة قيم الخصائص غير التابعة للنوع الجديد',
      format('product_id=%s, product_type_id=%s', new.id, v_product_type_id)
    );
  end if;
  return null;
end;
$;

drop trigger if exists product_attribute_type_change_guard on public.products;
create constraint trigger product_attribute_type_change_guard
after update of product_type_id on public.products
deferrable initially deferred
for each row
execute function public.guard_product_attribute_type_change();

-- Read-only preflight (run before deployment): must return zero.
-- select count(*) as invalid_rows
-- from public.product_attribute_values pav
-- join public.products p on p.id = pav.product_id
-- where not exists (
--   select 1 from public.product_type_attributes pta
--   where pta.product_type_id = p.product_type_id
--     and pta.attribute_id = pav.attribute_id
-- );

commit;
