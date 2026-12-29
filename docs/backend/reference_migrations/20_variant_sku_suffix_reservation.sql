-- CAT-02: reserve generated variant SKU suffixes atomically across concurrent clients.
-- Counter rows reserve a monotonically increasing suffix per generated base SKU.
-- Gaps are intentional when a client reserves a SKU but later abandons its save.

create table if not exists erp.variant_sku_counters (
  base_sku text primary key,
  last_suffix integer not null check (last_suffix >= 1),
  updated_at timestamptz not null default now()
);

alter table erp.variant_sku_counters enable row level security;
revoke all on table erp.variant_sku_counters from public, anon, authenticated, service_role;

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
      on conflict (base_sku) do update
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

comment on function public.reserve_variant_skus(text[]) is
  'Atomically reserves globally unique generated variant SKU candidates by base; gaps are allowed when a reserved candidate is not saved.';
