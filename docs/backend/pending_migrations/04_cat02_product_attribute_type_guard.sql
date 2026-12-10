-- CAT-02: enforce that every product attribute belongs to the product's current type.
-- This migration is an artifact only; it is NOT applied to Supabase by this task.
begin;

create or replace function public.guard_product_attribute_type()
returns trigger
language plpgsql
security invoker
set search_path = public, pg_temp
as $$
declare
  v_product_type_id bigint;
begin
  select p.product_type_id
    into v_product_type_id
    from public.products p
   where p.id = new.product_id;

  if not found or v_product_type_id is null or not exists (
    select 1
      from public.product_type_attributes pta
     where pta.product_type_id = v_product_type_id
       and pta.attribute_id = new.attribute_id
  ) then
    perform erp.raise_err(
      'ERP22',
      'INVALID_STATE',
      'الخاصية لا تتبع نوع المنتج المحدد',
      format(
        'product_id=%s, product_type_id=%s, attribute_id=%s',
        new.product_id,
        coalesce(v_product_type_id::text, 'null'),
        new.attribute_id
      )
    );
  end if;

  return new;
end;
$$;

drop trigger if exists product_attribute_type_guard
  on public.product_attribute_values;

create trigger product_attribute_type_guard
before insert or update of product_id, attribute_id
on public.product_attribute_values
for each row
execute function public.guard_product_attribute_type();

-- Verify the guard is installed and inspect pre-existing invalid rows before deployment.
-- A non-zero invalid_rows count must be reconciled before enabling this migration.
-- select count(*) as invalid_rows
-- from public.product_attribute_values pav
-- join public.products p on p.id = pav.product_id
-- where not exists (
--   select 1 from public.product_type_attributes pta
--   where pta.product_type_id = p.product_type_id
--     and pta.attribute_id = pav.attribute_id
-- );

commit;
