-- CAT-02 backend integrity: required variant options and global usage status.
-- This migration is additive. It does not change or delete existing product,
-- variant, barcode, inventory, document, or accounting rows.

create or replace function erp.assert_variant_option_integrity(p_variant_id bigint)
returns void
language plpgsql
security invoker
set search_path to ''
as $function$
declare
  v_product_type_id bigint;
begin
  select p.product_type_id
    into v_product_type_id
    from public.product_variants v
    join public.products p on p.id = v.product_id
   where v.id = p_variant_id;

  if not found then
    return;
  end if;

  -- Every stored value must belong to an option set assigned to this
  -- product type, and both the set and selected option must remain active.
  if exists (
    select 1
      from public.variant_option_values vov
      left join public.product_type_option_sets pto
        on pto.product_type_id = v_product_type_id
       and pto.option_set_id = vov.option_set_id
      left join public.option_sets os on os.id = vov.option_set_id
      left join public.options o
        on o.id = vov.option_id
       and o.option_set_id = vov.option_set_id
     where vov.variant_id = p_variant_id
       and (
         pto.option_set_id is null
         or os.is_active is distinct from true
         or o.is_active is distinct from true
       )
  ) then
    perform erp.raise_err(
      'ERP22',
      'INVALID_STATE',
      'خيارات المتغير لا تتوافق مع مجموعات خيارات نوع المنتج أو تحتوي خيارات معطلة',
      'variant_id=' || p_variant_id::text
    );
  end if;

  -- Every required, mapped option set must have a selected value per variant.
  if exists (
    select 1
      from public.product_type_option_sets pto
     where pto.product_type_id = v_product_type_id
       and pto.is_required
       and not exists (
         select 1
           from public.variant_option_values vov
          where vov.variant_id = p_variant_id
            and vov.option_set_id = pto.option_set_id
       )
  ) then
    perform erp.raise_err(
      'ERP22',
      'INVALID_STATE',
      'يجب تحديد قيمة لكل مجموعة خيارات إلزامية قبل حفظ المتغير',
      'variant_id=' || p_variant_id::text
    );
  end if;
end;
$function$;

create or replace function erp.guard_variant_option_value()
returns trigger
language plpgsql
security invoker
set search_path to ''
as $function$
begin
  if not exists (
    select 1
      from public.product_variants v
      join public.products p on p.id = v.product_id
      join public.product_type_option_sets pto
        on pto.product_type_id = p.product_type_id
       and pto.option_set_id = new.option_set_id
      join public.option_sets os
        on os.id = pto.option_set_id
       and os.is_active
      join public.options o
        on o.id = new.option_id
       and o.option_set_id = new.option_set_id
       and o.is_active
     where v.id = new.variant_id
  ) then
    perform erp.raise_err(
      'ERP22',
      'INVALID_STATE',
      'مجموعة الخيارات أو القيمة المحددة غير مرتبطة بنوع المنتج أو غير فعالة',
      'variant_id=' || new.variant_id::text ||
      ';option_set_id=' || new.option_set_id::text ||
      ';option_id=' || new.option_id::text
    );
  end if;

  return new;
end;
$function$;

create or replace function erp.trg_assert_variant_option_integrity()
returns trigger
language plpgsql
security invoker
set search_path to ''
as $function$
begin
  if tg_op = 'DELETE' then
    perform erp.assert_variant_option_integrity(old.variant_id);
    return null;
  end if;

  perform erp.assert_variant_option_integrity(new.variant_id);

  if tg_op = 'UPDATE' and old.variant_id is distinct from new.variant_id then
    perform erp.assert_variant_option_integrity(old.variant_id);
  end if;

  return null;
end;
$function$;

create or replace function erp.trg_assert_product_type_variant_options()
returns trigger
language plpgsql
security invoker
set search_path to ''
as $function$
declare
  v_type_ids bigint[];
  v_variant_id bigint;
begin
  if tg_op = 'DELETE' then
    v_type_ids := array[old.product_type_id];
  elsif tg_op = 'UPDATE' then
    v_type_ids := array[old.product_type_id, new.product_type_id];
  else
    v_type_ids := array[new.product_type_id];
  end if;

  for v_variant_id in
    select v.id
      from public.product_variants v
      join public.products p on p.id = v.product_id
     where p.product_type_id = any(v_type_ids)
     order by v.id
  loop
    perform erp.assert_variant_option_integrity(v_variant_id);
  end loop;

  return null;
end;
$function$;

create or replace function erp.trg_assert_product_variant_options()
returns trigger
language plpgsql
security invoker
set search_path to ''
as $function$
declare
  v_variant_id bigint;
begin
  for v_variant_id in
    select v.id
      from public.product_variants v
     where v.product_id = new.id
     order by v.id
  loop
    perform erp.assert_variant_option_integrity(v_variant_id);
  end loop;

  return null;
end;
$function$;

create or replace function erp.trg_assert_option_set_variant_options()
returns trigger
language plpgsql
security invoker
set search_path to ''
as $function$
declare
  v_option_set_ids bigint[];
  v_variant_id bigint;
begin
  if tg_op = 'UPDATE' then
    v_option_set_ids := array[old.id, new.id];
  else
    v_option_set_ids := array[new.id];
  end if;

  for v_variant_id in
    select distinct v.id
      from public.product_variants v
      join public.products p on p.id = v.product_id
     where exists (
       select 1
         from public.variant_option_values vov
        where vov.variant_id = v.id
          and vov.option_set_id = any(v_option_set_ids)
     )
        or exists (
       select 1
         from public.product_type_option_sets pto
        where pto.product_type_id = p.product_type_id
          and pto.option_set_id = any(v_option_set_ids)
          and pto.is_required
     )
     order by v.id
  loop
    perform erp.assert_variant_option_integrity(v_variant_id);
  end loop;

  return null;
end;
$function$;

create or replace function erp.trg_assert_option_variant_options()
returns trigger
language plpgsql
security invoker
set search_path to ''
as $function$
declare
  v_option_ids bigint[];
  v_variant_id bigint;
begin
  if tg_op = 'UPDATE' then
    v_option_ids := array[old.id, new.id];
  else
    v_option_ids := array[new.id];
  end if;

  for v_variant_id in
    select distinct vov.variant_id
      from public.variant_option_values vov
     where vov.option_id = any(v_option_ids)
     order by vov.variant_id
  loop
    perform erp.assert_variant_option_integrity(v_variant_id);
  end loop;

  return null;
end;
$function$;

drop trigger if exists trg_guard_variant_option_value on public.variant_option_values;
create trigger trg_guard_variant_option_value
before insert or update on public.variant_option_values
for each row execute function erp.guard_variant_option_value();

drop trigger if exists trg_variant_option_integrity on public.variant_option_values;
create constraint trigger trg_variant_option_integrity
after insert or update or delete on public.variant_option_values
deferrable initially deferred
for each row execute function erp.trg_assert_variant_option_integrity();

drop trigger if exists trg_variant_option_integrity on public.product_variants;
create constraint trigger trg_variant_option_integrity
after insert or update or delete on public.product_variants
deferrable initially deferred
for each row execute function erp.trg_assert_variant_option_integrity();

drop trigger if exists trg_product_type_variant_options on public.product_type_option_sets;
create constraint trigger trg_product_type_variant_options
after insert or update or delete on public.product_type_option_sets
deferrable initially deferred
for each row execute function erp.trg_assert_product_type_variant_options();

drop trigger if exists trg_product_variant_options on public.products;
create constraint trigger trg_product_variant_options
after update of product_type_id on public.products
deferrable initially deferred
for each row execute function erp.trg_assert_product_variant_options();

drop trigger if exists trg_option_set_variant_options on public.option_sets;
create constraint trigger trg_option_set_variant_options
after update of is_active on public.option_sets
deferrable initially deferred
for each row execute function erp.trg_assert_option_set_variant_options();

drop trigger if exists trg_option_variant_options on public.options;
create constraint trigger trg_option_variant_options
after update of is_active on public.options
deferrable initially deferred
for each row execute function erp.trg_assert_option_variant_options();

revoke all on function erp.assert_variant_option_integrity(bigint) from public, anon;
grant execute on function erp.assert_variant_option_integrity(bigint) to authenticated;

create index if not exists ix_cost_adjustments_variant_target
  on public.cost_adjustments (lower(target_type), target_id);

create or replace function public.get_product_variant_usage_status(p_product_id bigint)
returns table(variant_id bigint, is_protected boolean)
language plpgsql
stable
security definer
set search_path to ''
as $function$
begin
  if auth.uid() is null then
    perform erp.raise_err(
      'ERP16',
      'PERMISSION_DENIED',
      'يجب تسجيل الدخول لقراءة حالة استخدام المتغيرات'
    );
  end if;

  perform erp.require_perm(array['catalog.manage']);

  if not exists (
    select 1 from public.products p where p.id = p_product_id
  ) then
    perform erp.raise_err('ERP22', 'INVALID_STATE', 'المنتج غير موجود');
  end if;

  -- Intentionally company-wide: there is no branch/warehouse predicate here.
  -- Only the variant id and a boolean leave the function; no document,
  -- branch, quantity, balance, or cost details are disclosed.
  return query
  select
    v.id,
    (
      exists (
        select 1 from public.inventory_balances ib
         where ib.variant_id = v.id
           and (ib.quantity_on_hand <> 0 or ib.quantity_reserved <> 0)
      )
      or exists (select 1 from public.purchase_invoice_items x where x.variant_id = v.id)
      or exists (select 1 from public.purchase_return_items x where x.variant_id = v.id)
      or exists (select 1 from public.sale_items x where x.variant_id = v.id)
      or exists (select 1 from public.sales_return_items x where x.variant_id = v.id)
      or exists (select 1 from public.stock_adjustment_items x where x.variant_id = v.id)
      or exists (select 1 from public.stock_movements x where x.variant_id = v.id)
      or exists (select 1 from public.stock_transfer_items x where x.variant_id = v.id)
      or exists (
        select 1 from public.discount_targets x
         where lower(x.target_type) = 'variant'
           and x.target_id = v.id
      )
      or exists (
        select 1 from public.cost_adjustments x
         where lower(x.target_type) = 'variant'
           and x.target_id = v.id
      )
    ) as is_protected
  from public.product_variants v
  where v.product_id = p_product_id
  order by v.id;
end;
$function$;

revoke all on function public.get_product_variant_usage_status(bigint)
  from public, anon, service_role;
grant execute on function public.get_product_variant_usage_status(bigint)
  to authenticated;

comment on function public.get_product_variant_usage_status(bigint) is
  'Returns variant_id and is_protected only. Checks stock balances and all company-wide movement/document references across every branch; requires catalog.manage.';
comment on function erp.assert_variant_option_integrity(bigint) is
  'Internal integrity check: every variant option belongs to its product type and every required product-type option set has a value.';
