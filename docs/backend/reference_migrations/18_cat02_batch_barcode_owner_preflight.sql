-- Batch barcode ownership preflight for CAT-02.
-- The global UNIQUE(barcode) constraint remains the final race-safe authority.

create or replace function public.find_barcode_owners(p_barcodes text[])
returns table(
  barcode text,
  barcode_id bigint,
  variant_id bigint,
  product_id bigint,
  sku text,
  is_active boolean
)
language plpgsql
stable
security invoker
set search_path to ''
as $function$
begin
  if auth.uid() is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','يجب تسجيل الدخول لفحص ملكية الباركود');
  end if;

  perform erp.require_perm(array['catalog.manage']);

  if coalesce(cardinality(p_barcodes), 0) > 500 then
    perform erp.raise_err('ERP22','INVALID_STATE','لا يمكن فحص أكثر من 500 باركود في الطلب الواحد');
  end if;

  return query
  with requested as (
    select distinct btrim(x.value) as barcode
      from unnest(coalesce(p_barcodes, '{}'::text[])) as x(value)
     where nullif(btrim(x.value), '') is not null
  )
  select b.barcode::text, b.id, b.variant_id, v.product_id, v.sku::text, b.is_active
    from requested r
    join public.barcodes b on b.barcode = r.barcode
    join public.product_variants v on v.id = b.variant_id
   order by b.barcode, b.id;
end;
$function$;

revoke all on function public.find_barcode_owners(text[]) from public, anon, service_role;
grant execute on function public.find_barcode_owners(text[]) to authenticated;

comment on function public.find_barcode_owners(text[]) is
  'Batch preflight for up to 500 submitted barcode values. Requires catalog.manage and returns only matching barcode ownership rows; the unique barcode constraint remains authoritative.';
