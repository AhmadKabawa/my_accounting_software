-- Enforce safe variant deactivation at the database boundary.
-- The internal SECURITY DEFINER helper is not executable by API roles directly;
-- it returns a boolean only and sees company-wide references across all branches.

create or replace function erp.is_variant_protected(p_variant_id bigint)
returns boolean
language sql
stable
security definer
set search_path to ''
as $function$
  select
    exists (
      select 1 from public.inventory_balances ib
       where ib.variant_id = p_variant_id
         and (ib.quantity_on_hand <> 0 or ib.quantity_reserved <> 0)
    )
    or exists (select 1 from public.purchase_invoice_items x where x.variant_id = p_variant_id)
    or exists (select 1 from public.purchase_return_items x where x.variant_id = p_variant_id)
    or exists (select 1 from public.sale_items x where x.variant_id = p_variant_id)
    or exists (select 1 from public.sales_return_items x where x.variant_id = p_variant_id)
    or exists (select 1 from public.stock_adjustment_items x where x.variant_id = p_variant_id)
    or exists (select 1 from public.stock_movements x where x.variant_id = p_variant_id)
    or exists (select 1 from public.stock_transfer_items x where x.variant_id = p_variant_id)
    or exists (
      select 1 from public.discount_targets x
       where lower(x.target_type) = 'variant'
         and x.target_id = p_variant_id
    )
    or exists (
      select 1 from public.cost_adjustments x
       where lower(x.target_type) = 'variant'
         and x.target_id = p_variant_id
    );
$function$;

revoke all on function erp.is_variant_protected(bigint)
  from public, anon, authenticated, service_role;

create or replace function erp.guard_variant_deactivation()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
begin
  if old.is_active is true
     and new.is_active is false
     and erp.is_variant_protected(old.id) then
    perform erp.raise_err(
      'ERP22',
      'INVALID_STATE',
      'لا يمكن تعطيل المتغير لوجود رصيد أو حركة أو مستند مرتبط به',
      'variant_id=' || old.id::text
    );
  end if;

  return new;
end;
$function$;

revoke all on function erp.guard_variant_deactivation()
  from public, anon, authenticated, service_role;

drop trigger if exists trg_guard_variant_deactivation on public.product_variants;
create trigger trg_guard_variant_deactivation
before update of is_active on public.product_variants
for each row execute function erp.guard_variant_deactivation();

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

  return query
  select v.id, erp.is_variant_protected(v.id)
    from public.product_variants v
   where v.product_id = p_product_id
   order by v.id;
end;
$function$;

revoke all on function public.get_product_variant_usage_status(bigint)
  from public, anon, service_role;
grant execute on function public.get_product_variant_usage_status(bigint)
  to authenticated;

comment on function erp.is_variant_protected(bigint) is
  'Internal company-wide boolean-only usage check. Not directly executable by API roles.';
comment on function erp.guard_variant_deactivation() is
  'Blocks direct variant deactivation whenever company-wide stock, movement, or document usage exists.';
comment on function public.get_product_variant_usage_status(bigint) is
  'Returns variant_id and is_protected only; company-wide across all branches and requires catalog.manage. Database trigger enforces the same protection on direct is_active updates.';
