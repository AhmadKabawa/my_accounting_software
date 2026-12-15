-- Correct PL/pgSQL name resolution in the generated variant SKU reservation RPC.
-- The output column base_sku is also a PL/pgSQL variable; use the table's
-- primary-key constraint explicitly in the UPSERT target.

create or replace function public.reserve_variant_skus(p_base_skus text[])
returns table(base_sku text, reserved_sku text)
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_base text;
  v_suffix integer;
  v_candidate text;
begin
  if auth.uid() is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','يجب تسجيل الدخول لحجز رموز المتغيرات');
  end if;

  perform erp.require_perm(array['catalog.manage']);

  if coalesce(cardinality(p_base_skus), 0) > 200 then
    perform erp.raise_err('ERP22','INVALID_STATE','لا يمكن حجز أكثر من 200 رمز متغير في الطلب الواحد');
  end if;

  for v_base in
    select normalized
      from (
        select upper(btrim(x.value)) as normalized, min(x.ordinality) as first_position
          from unnest(coalesce(p_base_skus, '{}'::text[])) with ordinality as x(value, ordinality)
         where nullif(btrim(x.value), '') is not null
         group by upper(btrim(x.value))
      ) requested
     order by first_position
  loop
    if length(v_base) > 100 or v_base !~ '^[A-Z0-9*-]+$' then
      perform erp.raise_err('ERP22','INVALID_STATE','صيغة SKU المولد غير صالحة');
    end if;

    loop
      insert into erp.variant_sku_counters(base_sku, last_suffix)
      values (v_base, 1)
      on conflict on constraint variant_sku_counters_pkey do update
        set last_suffix = erp.variant_sku_counters.last_suffix + 1,
            updated_at = now()
      returning last_suffix into v_suffix;

      v_candidate := case
        when v_suffix = 1 then v_base
        else v_base || '-' || v_suffix::text
      end;

      if length(v_candidate) > 100 then
        perform erp.raise_err('ERP22','INVALID_STATE','تجاوز SKU المولد الحد الأقصى للطول');
      end if;

      if not exists (
        select 1 from public.product_variants pv where pv.sku = v_candidate
      ) then
        base_sku := v_base;
        reserved_sku := v_candidate;
        return next;
        exit;
      end if;
    end loop;
  end loop;
end;
$function$;

revoke all on function public.reserve_variant_skus(text[]) from public, anon, service_role;
grant execute on function public.reserve_variant_skus(text[]) to authenticated;
