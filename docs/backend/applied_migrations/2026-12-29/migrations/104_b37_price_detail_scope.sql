do $baseline$ begin assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.resolve_price_detail(bigint,bigint,bigint,timestamp with time zone)'::regprocedure)='8e4dc7c10528ea99a9fd368f4dfc952b', 'Unexpected price-detail baseline'; end $baseline$;
CREATE OR REPLACE FUNCTION public.resolve_price_detail(p_variant bigint, p_price_list bigint, p_display_currency bigint DEFAULT NULL::bigint, p_at timestamp with time zone DEFAULT now())
 RETURNS TABLE(amount numeric, currency_id bigint, source text, price_source text, fixed_non_base boolean, original_currency_id bigint, original_amount numeric)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  perform erp.require_perm(array['catalog.manage','pricing.manage','sales.create']);
  if auth.uid() is not null
     and not erp.has_any_permission(array['catalog.manage','pricing.manage'])
     and not exists(select 1 from erp.allowed_price_list_ids(null::bigint,null::bigint) a(id)
                    where a.id=p_price_list) then
    perform erp.raise_err('ERP23','PRICE_LIST_NOT_ALLOWED','Price list not allowed');
  end if;
  return query
  select r.amount, r.currency_id,
         case when r.source like 'RULE:%' and not erp.has_any_permission(array['pricing.manage','costs.view']) then 'RULE' else r.source end,
         r.price_source, r.fixed_non_base, r.original_currency_id, r.original_amount
    from erp.resolve_price_core(p_variant, p_price_list, p_display_currency, p_at) r;
end $function$;
notify pgrst,'reload schema';
