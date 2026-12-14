do $m$
declare d text; n text;
begin
  d := pg_get_functiondef('public.get_price_alerts(bigint)'::regprocedure);
  n := replace(d, 'FUNCTION public.get_price_alerts(p_price_list_id bigint)', 'FUNCTION erp.price_alerts(p_price_list_id bigint, p_product_id bigint)');
  n := regexp_replace(n, E'  if not \\(erp\\.has_permission\\(''pricing\\.manage''\\) or erp\\.has_permission\\(''costs\\.view''\\)\\) then\\s+perform erp\\.raise_err\\(''ERP16''[^\n]+\\s+end if;\n', '');
  n := replace(n, 'where v.is_active' || E'\n', 'where v.is_active and (p_product_id is null or v.product_id = p_product_id)' || E'\n');
  if position('erp.price_alerts' in n) = 0 or position('ERP16' in n) > 0 or position('v.product_id = p_product_id' in n) = 0 then
    raise exception 'patch failed';
  end if;
  execute n;
end $m$;
revoke all on function erp.price_alerts(bigint,bigint) from public, anon, authenticated;
grant execute on function erp.price_alerts(bigint,bigint) to service_role;

create or replace function public.get_price_alerts(p_price_list_id bigint)
returns table(variant_id bigint, product_id bigint, sku text, alert_type text, status text, effective_price numeric, currency_id bigint, fixed_amount numeric, fixed_currency_id bigint, rule_id bigint, rule_price numeric, difference numeric, cost_base numeric, margin_percent numeric, min_margin_percent numeric)
language plpgsql stable security definer set search_path to ''
as $f$
begin
  if not (erp.has_permission('pricing.manage') or erp.has_permission('costs.view')) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','غير مصرح بقراءة تنبيهات الأسعار');
  end if;
  return query select * from erp.price_alerts(p_price_list_id, null);
end $f$;

create or replace function public.get_price_alerts_for_product(p_product_id bigint, p_price_list_id bigint default null)
returns table(price_list_id bigint, variant_id bigint, product_id bigint, sku text, alert_type text, status text, effective_price numeric, currency_id bigint, fixed_amount numeric, fixed_currency_id bigint, rule_id bigint, rule_price numeric, difference numeric, cost_base numeric, margin_percent numeric, min_margin_percent numeric)
language plpgsql stable security definer set search_path to ''
as $f$
#variable_conflict use_column
begin
  if not (erp.has_permission('pricing.manage') or erp.has_permission('costs.view')) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','غير مصرح بقراءة تنبيهات الأسعار');
  end if;
  if not exists (select 1 from public.products p where p.id = p_product_id) then
    perform erp.raise_err('ERP22','INVALID_STATE','المنتج غير موجود');
  end if;
  if p_price_list_id is not null and not exists (select 1 from public.price_lists pl
        where pl.id = p_price_list_id and pl.is_active and pl.merged_into_id is null) then
    perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار غير موجودة أو غير فعالة');
  end if;
  return query
    select pl.id, a.*
      from public.price_lists pl
      cross join lateral erp.price_alerts(pl.id, p_product_id) with ordinality a(variant_id, product_id, sku, alert_type, status, effective_price, currency_id, fixed_amount, fixed_currency_id, rule_id, rule_price, difference, cost_base, margin_percent, min_margin_percent, ord)
     where pl.is_active and pl.merged_into_id is null
       and (p_price_list_id is null or pl.id = p_price_list_id)
     order by pl.id, a.ord;
end $f$;
revoke all on function public.get_price_alerts_for_product(bigint,bigint) from public, anon;
grant execute on function public.get_price_alerts_for_product(bigint,bigint) to authenticated, service_role;