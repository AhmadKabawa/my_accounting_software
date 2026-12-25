-- Price alerts paged by PRODUCT. Requires pr11d (erp.price_alerts).
begin;

create or replace function public.get_price_alerts_by_product(
  p_price_list_id bigint,
  p_alert_type text default null,
  p_search text default '',
  p_offset integer default 0,
  p_limit integer default 20
)
returns jsonb
language plpgsql stable security definer set search_path to '' as $f$
declare
  v_search text := lower(btrim(coalesce(p_search, '')));
  v_result jsonb;
begin
  if not (erp.has_permission('pricing.manage') or erp.has_permission('costs.view')) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','غير مصرح بقراءة تنبيهات الأسعار');
  end if;
  if p_offset is null or p_offset < 0 or p_limit is null
      or p_limit < 1 or p_limit > 50 or length(v_search) > 200 then
    perform erp.raise_err('ERP22','INVALID_STATE','صفحة تنبيهات غير صالحة');
  end if;

  with raw as materialized (
    select a.*, p.name::text as product_name, v.variant_name::text as variant_name
      from erp.price_alerts(p_price_list_id, null) a
      join public.products p on p.id = a.product_id
      join public.product_variants v on v.id = a.variant_id
  ), matched as materialized (
    select * from raw r
     where v_search = ''
        or strpos(lower(r.product_name), v_search) > 0
        or r.product_id in (
             select s.product_id from raw s where strpos(lower(s.sku), v_search) > 0)
  ), filtered as materialized (
    select * from matched m where p_alert_type is null or m.alert_type = p_alert_type
  ), page as materialized (
    select f.product_id, f.product_name,
           count(*) as alert_count,
           count(distinct f.variant_id) as variant_count,
           row_number() over (order by
             bool_or(f.alert_type = 'BELOW_COST') desc,
             bool_or(f.alert_type = 'BELOW_MIN_MARGIN') desc,
             count(distinct f.variant_id) desc, f.product_name, f.product_id) as position
      from filtered f
     group by f.product_id, f.product_name
     order by position
     offset p_offset limit p_limit
  )
  select jsonb_build_object(
    'total_count', (select count(distinct product_id) from filtered),
    'all_count', (select count(distinct product_id) from matched),
    'type_counts', coalesce((
      select jsonb_object_agg(t.alert_type, t.n)
        from (select alert_type, count(distinct product_id) as n
                from matched group by alert_type) t), '{}'::jsonb),
    'base_currency_code', (select c.code from public.currencies c
                            where c.id = erp.base_currency_id()),
    'items', coalesce((
      select jsonb_agg(jsonb_build_object(
        'product_id', g.product_id,
        'product_name', g.product_name,
        'alert_count', g.alert_count,
        'variant_count', g.variant_count,
        'alerts', (
          select jsonb_agg(to_jsonb(f) || jsonb_build_object(
              'currency_code', (select c.code from public.currencies c where c.id = f.currency_id),
              'fixed_currency_code', (select c.code from public.currencies c where c.id = f.fixed_currency_id))
            order by f.sku, f.variant_id, f.alert_type)
            from filtered f where f.product_id = g.product_id)
      ) order by g.position)
      from page g), '[]'::jsonb)
  ) into v_result;
  return v_result;
end $f$;

revoke all on function public.get_price_alerts_by_product(bigint,text,text,integer,integer)
  from public, anon;
grant execute on function public.get_price_alerts_by_product(bigint,text,text,integer,integer)
  to authenticated, service_role;
notify pgrst,'reload schema';
commit;
