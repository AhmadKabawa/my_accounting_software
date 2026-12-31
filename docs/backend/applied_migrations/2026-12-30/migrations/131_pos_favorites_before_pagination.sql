set local search_path=pg_catalog,public;
set local lock_timeout='4s';
do $baseline$
begin
  if to_regprocedure('public.pos_catalog_favorite_products(bigint,bigint,bigint,bigint[],text,bigint,boolean,text,integer,integer)') is not null
     or not exists (
       select 1 from pg_proc p where p.oid=to_regprocedure('public.pos_catalog_products(bigint,bigint,bigint,text,bigint,boolean,text,integer,integer)')
          and p.proowner='postgres'::regrole and p.proacl::text='{postgres=X/postgres,authenticated=X/postgres,service_role=X/postgres}'
          and md5(pg_get_functiondef(p.oid))='0e4ba655a83a597de9addf6d71088599'
     )
     or md5(pg_get_functiondef('erp.pos_catalog_terminal58(bigint)'::regprocedure)) is distinct from '74d0cbf17d4f31902ac513fb7c3777d5'
     or md5(pg_get_functiondef('erp.pos_catalog_variant_rows58(bigint,bigint,bigint,bigint)'::regprocedure)) is distinct from '214e3f4ae56bf2d276044d63e1f99fe1' then
    raise exception '131 POS catalog baseline changed';
  end if;
end $baseline$;

CREATE FUNCTION public.pos_catalog_favorite_products(p_terminal bigint, p_price_list bigint, p_currency bigint, p_favorite_product_ids bigint[], p_query text DEFAULT ''::text, p_category bigint DEFAULT NULL::bigint, p_only_available boolean DEFAULT true, p_sort text DEFAULT 'NAME'::text, p_limit integer DEFAULT 60, p_offset integer DEFAULT 0)
 RETURNS TABLE(product_id bigint, name text, category_id bigint, image text, price_min text, price_max text, available text, variant_count bigint, single_variant_id bigint, matched_variant_id bigint)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.pos_terminals; needle text:=btrim(coalesce(p_query,''));
begin
  t:=erp.pos_catalog_terminal58(p_terminal);
  if p_sort is null or p_sort not in ('NAME','BEST_SELLING') then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid catalog sort');
  end if;
  return query with variants as materialized (
    select * from erp.pos_catalog_variant_rows58(p_terminal,p_price_list,p_currency) v
    where p_favorite_product_ids is null or v.product_id=any(p_favorite_product_ids)
  ), matches as (
    select v.product_id,count(distinct v.variant_id) filter(where exists(
      select 1 from public.barcodes bc where bc.variant_id=v.variant_id
        and bc.is_active and bc.barcode=needle)) barcode_count,
      min(v.variant_id) filter(where exists(select 1 from public.barcodes bc where bc.variant_id=v.variant_id
        and bc.is_active and bc.barcode=needle)) barcode_variant
    from variants v
    where needle='' or position(lower(needle) in lower(v.name))>0
      or position(lower(needle) in lower(v.sku))>0
      or exists(select 1 from public.barcodes bc where bc.variant_id=v.variant_id and bc.is_active and bc.barcode=needle)
    group by v.product_id
  ), sold as (
    select pv.product_id,sum(si.quantity) quantity
    from public.sales s join public.sale_items si on si.sale_id=s.id
    join public.product_variants pv on pv.id=si.variant_id
    where p_sort='BEST_SELLING' and s.branch_id=t.branch_id and s.doc_status='POSTED'
      and s.sale_date>=now()-interval '30 days'
    group by pv.product_id
  ), grouped as (
    select v.product_id,min(v.name) name,min(v.image) image,min(v.price) price_min,
      max(v.price) price_max,sum(v.available) available,count(*) variant_count,min(v.variant_id) single_variant_id
    from variants v join matches m on m.product_id=v.product_id
    where p_category is null or exists(select 1 from public.product_categories pc
      where pc.product_id=v.product_id and pc.category_id=p_category)
    group by v.product_id
  )
  select g.product_id,g.name,
    (select pc.category_id from public.product_categories pc join public.categories c on c.id=pc.category_id
      where pc.product_id=g.product_id and c.is_active
        and (p_category is null or pc.category_id=p_category)
      order by pc.is_primary desc,pc.category_id limit 1),
    g.image,g.price_min::text,g.price_max::text,g.available::text,g.variant_count,
    case when g.variant_count=1 then g.single_variant_id end,
    case when needle<>'' and m.barcode_count=1 then m.barcode_variant end
  from grouped g join matches m on m.product_id=g.product_id
  left join sold s on s.product_id=g.product_id
  where not coalesce(p_only_available,true) or g.available>0
  order by case when p_sort='BEST_SELLING' then coalesce(s.quantity,0) end desc,g.name,g.product_id
  limit greatest(1,least(coalesce(p_limit,60),100))
  offset greatest(0,least(coalesce(p_offset,0),10000));
end $function$;

revoke execute on function public.pos_catalog_favorite_products(bigint,bigint,bigint,bigint[],text,bigint,boolean,text,integer,integer) from public, anon, service_role;
grant execute on function public.pos_catalog_favorite_products(bigint,bigint,bigint,bigint[],text,bigint,boolean,text,integer,integer) to authenticated;

CREATE OR REPLACE FUNCTION public.pos_catalog_products(p_terminal bigint, p_price_list bigint, p_currency bigint, p_query text DEFAULT ''::text, p_category bigint DEFAULT NULL::bigint, p_only_available boolean DEFAULT true, p_sort text DEFAULT 'NAME'::text, p_limit integer DEFAULT 60, p_offset integer DEFAULT 0)
 RETURNS TABLE(product_id bigint, name text, category_id bigint, image text, price_min text, price_max text, available text, variant_count bigint, single_variant_id bigint, matched_variant_id bigint)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $legacy$
  select *
  from public.pos_catalog_favorite_products(p_terminal,p_price_list,p_currency,null::bigint[],
    p_query,p_category,p_only_available,p_sort,p_limit,p_offset);
$legacy$;

notify pgrst, 'reload schema';
