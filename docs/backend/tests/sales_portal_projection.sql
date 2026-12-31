-- Rollback-only projection tests. Replace context, not catalog logic.
begin;
do $setup$
declare n text; src text;
begin
 foreach n in array array['variant_prices','product_variants','products','inventory_balances','warehouses','product_color_components','colors','color_images','product_colors','product_categories','product_seasons','product_sports','product_age_groups','product_genders','barcodes','categories','seasons','sports','age_groups','genders','sizes','brands','product_images','product_materials','materials','product_fabrics','fabric_types','product_care_instructions','care_instructions'] loop
  execute format('create temp table %I as select * from public.%I with no data',n,n);
 end loop;
end $setup$;
create function pg_temp.portal_context(b bigint,a text) returns jsonb language sql stable as $$
 select jsonb_build_object('mode',case when b=1 then 'hidden' else 'level' end,
 'price_visible',false,'show_unavailable',false,'low_stock_threshold',3);
$$;
do $setup$
declare n text; src text;
begin
 foreach n in array array['erp.portal_variants','erp.portal_colors','erp.portal_catalog',
  'public.portal_catalog_products','public.portal_catalog_facets','public.portal_product_details'] loop
  src:=pg_get_functiondef(n::regproc);
  src:=replace(replace(src,'public.','pg_temp.'),'erp.portal_context','pg_temp.portal_context');
  foreach n in array array['portal_variants','portal_colors','portal_catalog'] loop
   src:=replace(src,'erp.'||n||'(','pg_temp.'||n||'(');
  end loop;
  execute src;
 end loop;
end $setup$;
insert into pg_temp.products(id,name,status) values (1,'A','published'),(2,'B','published');
insert into pg_temp.product_variants(id,product_id,sku,is_active) values (1,1,'a',true),(2,2,'b',true);
insert into pg_temp.warehouses(id,branch_id,is_active,is_sellable) values (1,1,true,true),(2,2,true,true);
insert into pg_temp.inventory_balances(warehouse_id,variant_id,quantity_on_hand,quantity_reserved)
 values(1,1,77,0),(2,1,77,0);
do $check$
declare q jsonb:='{"only_available":true,"price_min":999999,"price_max":0,"sort":"price_desc"}';
 p jsonb; f jsonb; d jsonb;
begin
 p:=pg_temp.portal_catalog_products(1,'{}','customer');
 f:=pg_temp.portal_catalog_facets(1,'{}','customer');
 d:=pg_temp.portal_product_details(1,2,'customer');
 assert p=pg_temp.portal_catalog_products(1,q,'customer');
 assert f=pg_temp.portal_catalog_facets(1,q,'customer');
 assert p->>'total'='2' and p#>'{items,0,price}'='null'::jsonb;
 assert f @> '{"price":null,"price_visible":false,"availability_filter_enabled":false}';
 assert d#>'{variants,0}' @> '{"selectable":true,"stock":{"mode":"hidden"},"price":null}';
 assert (p::text||f::text||d::text) !~ '"(quantity|cost|margin|warehouse_id|quantity_on_hand|quantity_reserved)"';
 d:=pg_temp.portal_product_details(2,2,'customer');
 assert d#>'{variants,0,stock}'='{"mode":"level","level":"out"}'::jsonb;
 assert d#>>'{variants,0,selectable}'='false';
 assert pg_temp.portal_catalog_products(2,q,'customer')->>'total'='1';
end $check$;
select 'projection checks passed' as result;
rollback;
