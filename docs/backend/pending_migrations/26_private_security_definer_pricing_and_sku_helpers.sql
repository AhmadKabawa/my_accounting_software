-- Keep PostgREST entry points SECURITY INVOKER. Move privileged counter
-- mutation and pricing serialization behind private erp-schema helpers that
-- enforce the caller's authenticated identity and permissions themselves.

create or replace function erp.reserve_variant_skus(p_base_skus text[])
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
    select upper(btrim(x.value))
      from unnest(coalesce(p_base_skus, '{}'::text[])) with ordinality as x(value, ordinality)
     where nullif(btrim(x.value), '') is not null
     order by x.ordinality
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

revoke all on function erp.reserve_variant_skus(text[]) from public, anon, service_role;
grant execute on function erp.reserve_variant_skus(text[]) to authenticated;

create or replace function public.reserve_variant_skus(p_base_skus text[])
returns table(base_sku text, reserved_sku text)
language sql
security invoker
set search_path = ''
as $function$
  select * from erp.reserve_variant_skus(p_base_skus);
$function$;

revoke all on function public.reserve_variant_skus(text[]) from public, anon, service_role;
grant execute on function public.reserve_variant_skus(text[]) to authenticated;

create or replace function erp.pricing_rule_json_for_authenticated(p_rule_id bigint)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
begin
  if auth.uid() is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','يجب تسجيل الدخول لقراءة قواعد التسعير');
  end if;

  perform erp.require_perm(array['pricing.manage','costs.view']);
  return erp.pricing_rule_json(p_rule_id);
end;
$function$;

revoke all on function erp.pricing_rule_json_for_authenticated(bigint) from public, anon, service_role;
grant execute on function erp.pricing_rule_json_for_authenticated(bigint) to authenticated;

create or replace function public.list_pricing_rule_details(
  p_status text default null,
  p_price_list_id bigint default null,
  p_search text default null,
  p_limit integer default 100,
  p_offset integer default 0
)
returns jsonb
language plpgsql
stable
security invoker
set search_path = ''
as $function$
declare
  v_result jsonb;
begin
  select coalesce(
    jsonb_agg(
      erp.pricing_rule_json_for_authenticated(r.rule_id)
      order by r.is_system desc, r.is_forced desc, r.priority, r.rule_id
    ),
    '[]'::jsonb
  )
    into v_result
    from public.list_pricing_rules(
      p_status,
      p_price_list_id,
      p_search,
      p_limit,
      p_offset
    ) r;

  return v_result;
end;
$function$;

revoke all on function public.list_pricing_rule_details(text,bigint,text,integer,integer) from public, anon, service_role;
grant execute on function public.list_pricing_rule_details(text,bigint,text,integer,integer) to authenticated;
