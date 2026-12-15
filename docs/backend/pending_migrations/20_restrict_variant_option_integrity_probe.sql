-- Restrict direct invocation of the internal variant-option validator.
-- Trigger callers need catalog.manage or masterdata.manage; no other caller
-- should be able to probe variant-option completeness.
create or replace function erp.assert_variant_option_integrity(p_variant_id bigint)
returns void
language plpgsql
security invoker
set search_path to ''
as $function$
declare
  v_product_type_id bigint;
begin
  if not (
    erp.has_permission('catalog.manage')
    or erp.has_permission('masterdata.manage')
  ) then
    perform erp.raise_err(
      'ERP16',
      'PERMISSION_DENIED',
      'غير مصرح بالتحقق من سلامة خيارات المتغير'
    );
  end if;

  select p.product_type_id
    into v_product_type_id
    from public.product_variants v
    join public.products p on p.id = v.product_id
   where v.id = p_variant_id;

  if not found then
    return;
  end if;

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
