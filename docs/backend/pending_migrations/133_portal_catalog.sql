-- Catalog projection. Helpers are invoker-only and not granted to API roles.
create function erp.portal_context(b bigint,a text) returns jsonb language plpgsql stable set search_path='' as $$
declare v jsonb; l public.price_lists;
begin
 perform erp.portal_guard(b,'sales_portal.access');
 if a is null or a not in ('staff','customer') then perform erp.portal_rule('INVALID_AUDIENCE'); end if;
 v:=erp.portal_policy(b)->'values';
 select * into l from public.price_lists where is_active and is_default and merged_into_id is null order by id limit 1;
 return v||jsonb_build_object('mode',case when a='staff' then v->>'stock_display'
   when v->>'stock_display'='hidden' then 'hidden' else v->>'customer_mode_stock' end,
   'price_visible',a='staff' or (v->>'customer_mode_price')::boolean,
   'currency', (select jsonb_build_object('currency_id',id,'code',code,'decimal_places',decimal_places,'rounding_method',rounding_method)
     from public.currencies where id=l.currency_id),
   'currency_id',l.currency_id,'price_list_id',l.id);
end $$;

create function erp.portal_stock(v jsonb,n numeric) returns jsonb language sql immutable set search_path='' as $$
 select case v->>'mode' when 'exact' then jsonb_build_object('mode','exact','quantity',n::text)
 when 'level' then jsonb_build_object('mode','level','level',case when n<=0 then 'out'
 when n<=(v->>'low_stock_threshold')::int then 'low' else 'available' end)
 else '{"mode":"hidden"}'::jsonb end;
$$;

create function erp.portal_variants(b bigint,ctx jsonb,pid bigint default null)
 returns table(vid bigint,product bigint,sku text,pc bigint,sz bigint,qty numeric,price numeric)
 language sql stable set search_path='' as $$
 select v.id,v.product_id,v.sku::text,v.product_color_id,v.size_id,
 greatest(0,coalesce(inv.n,0)),case when (ctx->>'price_visible')::boolean then vp.amount end
 from public.product_variants v join public.products p on p.id=v.product_id
 left join lateral (select sum(i.quantity_on_hand-i.quantity_reserved) n
   from public.inventory_balances i join public.warehouses w on i.warehouse_id=w.id
   where w.branch_id=b and w.is_active and w.is_sellable and i.variant_id=v.id) inv on true
 left join lateral (select amount from public.variant_prices where variant_id=v.id
   and price_list_id=(ctx->>'price_list_id')::bigint and currency_id=(ctx->>'currency_id')::bigint
   and valid_from<=now() and (valid_to is null or valid_to>now())
   order by valid_from desc,id desc limit 1) vp on true
 where p.status='published' and v.is_active and (pid is null or pid=p.id);
$$;

create function erp.portal_colors(pid bigint) returns jsonb language sql stable set search_path='' as $$
 select coalesce(jsonb_agg(jsonb_build_object('product_color_id',pc.id,'name',pc.name,
 'hex',(select c.hex_code from public.product_color_components k join public.colors c on c.id=k.color_id
 where k.product_color_id=pc.id order by k.is_primary desc,k.sort_order,k.id limit 1),
 'image_urls',array(select image_url from public.color_images where product_color_id=pc.id
 order by is_primary desc,sort_order,id)) order by pc.name,pc.id),'[]')
 from public.product_colors pc where pc.product_id=pid and exists(
 select from public.product_variants where product_id=pid and product_color_id=pc.id and is_active);
$$;

create function erp.portal_range(ctx jsonb,lo numeric,hi numeric) returns jsonb language sql immutable set search_path='' as $$
 select case when lo is not null then jsonb_build_object('min',lo::text,'max',hi::text,
 'currency_id',ctx->'currency_id','currency',ctx->'currency') end;
$$;

create function erp.portal_catalog(b bigint,q jsonb,a text,facets boolean) returns jsonb
language plpgsql stable set search_path='' as $$
declare ctx jsonb:=erp.portal_context(b,a); query text:=btrim(coalesce(q->>'q',''));
 n int:=least(60,greatest(1,coalesce((q->>'limit')::int,24))); off int:=greatest(0,(q->>'offset')::int);
 sort_key text:=q->>'sort'; response jsonb;
begin
 if not (ctx->>'price_visible')::boolean then
  q:=q-'price_min'-'price_max';
  if sort_key in ('price_asc','price_desc') then sort_key:='name'; end if;
 end if;
 with variants as materialized (
  select v.*,p.name,p.brand_id,p.created_at,
   array(select category_id from public.product_categories where product_id=p.id order by is_primary desc,category_id) categories,
   array(select color_id from public.product_color_components where product_color_id=v.pc) colors,
   array(select season_id from public.product_seasons where product_id=p.id) seasons,
   array(select sport_id from public.product_sports where product_id=p.id) sports,
   array(select age_group_id from public.product_age_groups where product_id=p.id) age_groups,
   array(select gender_id from public.product_genders where product_id=p.id) genders,
   (query<>'' and (lower(v.sku)=lower(query) or exists(select from public.barcodes bc
    where bc.variant_id=v.vid and bc.is_active and bc.barcode=query))) matched
  from erp.portal_variants(b,ctx) v join public.products p on p.id=v.product),
 eligible as materialized (
  select x.*,array_remove(array[
   case when jsonb_array_length(q->'category_ids')>0 and not (categories && array(select jsonb_array_elements_text(q->'category_ids')::bigint)) then 'category' end,
   case when jsonb_array_length(q->'color_ids')>0 and not (colors && array(select jsonb_array_elements_text(q->'color_ids')::bigint)) then 'color' end,
   case when jsonb_array_length(q->'season_ids')>0 and not (seasons && array(select jsonb_array_elements_text(q->'season_ids')::bigint)) then 'season' end,
   case when jsonb_array_length(q->'sport_ids')>0 and not (sports && array(select jsonb_array_elements_text(q->'sport_ids')::bigint)) then 'sport' end,
   case when jsonb_array_length(q->'age_group_ids')>0 and not (age_groups && array(select jsonb_array_elements_text(q->'age_group_ids')::bigint)) then 'age_group' end,
   case when jsonb_array_length(q->'gender_ids')>0 and not (genders && array(select jsonb_array_elements_text(q->'gender_ids')::bigint)) then 'gender' end,
   case when jsonb_array_length(q->'size_ids')>0 and not (array[x.sz] && array(select jsonb_array_elements_text(q->'size_ids')::bigint)) then 'size' end,
   case when jsonb_array_length(q->'brand_ids')>0 and not (array[x.brand_id] && array(select jsonb_array_elements_text(q->'brand_ids')::bigint)) then 'brand' end,
   case when (q->>'price_min' is not null and (x.price is null or x.price<(q->>'price_min')::numeric))
    or (q->>'price_max' is not null and (x.price is null or x.price>(q->>'price_max')::numeric)) then 'price' end
  ],null) misses
  from variants x where (query='' or x.matched or strpos(lower(x.name),lower(query))>0 or strpos(lower(x.sku),lower(query))>0)
  and (ctx->>'mode'='hidden' or x.qty>0 or ((ctx->>'show_unavailable')::boolean and not coalesce((q->>'only_available')::boolean,false)))),
 groups as (
  select product,name,brand_id,created_at,min(price) lo,max(price) hi,
  min(vid) filter (where matched) matched_variant_id
  from eligible where cardinality(misses)=0 group by product,name,brand_id,created_at),
 page as (
  select *,row_number() over(order by case when sort_key='newest' then created_at end desc,
   case when sort_key='price_asc' then lo end asc nulls last,
   case when sort_key='price_desc' then hi end desc nulls last,
   case when sort_key is null or sort_key not in ('newest','price_asc','price_desc') then name end,product) seq
  from groups order by seq limit n offset off),
 choices as (
  select x.product,opts.k,opts.id,opts.name,opts.parent_id from eligible x cross join lateral (
   select 'categories' k,id,name,parent_id from public.categories where is_active and id=any(categories) and x.misses<@array['category']
   union all
   select 'colors' k,id,name,null::bigint parent_id from public.colors where is_active and id=any(colors) and x.misses<@array['color']
   union all
   select 'seasons' k,id,name,null::bigint parent_id from public.seasons where is_active and id=any(seasons) and x.misses<@array['season']
   union all
   select 'sports' k,id,name,null::bigint parent_id from public.sports where is_active and id=any(sports) and x.misses<@array['sport']
   union all
   select 'age_groups' k,id,name,null::bigint parent_id from public.age_groups where is_active and id=any(age_groups) and x.misses<@array['age_group']
   union all
   select 'genders' k,id,name,null::bigint parent_id from public.genders where is_active and id=any(genders) and x.misses<@array['gender']
   union all
   select 'sizes' k,id,name,null::bigint parent_id from public.sizes where is_active and id=any(array[x.sz]) and x.misses<@array['size']
   union all
   select 'brands' k,id,name,null::bigint parent_id from public.brands where is_active and id=any(array[x.brand_id]) and x.misses<@array['brand']
  ) opts),
 counts as (select k,id,name,parent_id,count(distinct product) cnt from choices group by k,id,name,parent_id),
 options as (select k,jsonb_agg(jsonb_build_object('id',id,'name',name,'parent_id',parent_id,'count',cnt) order by name,id) items
 from counts group by k)
 select case when facets then
  '{"brands":[],"colors":[],"categories":[],"sizes":[],"sports":[],"seasons":[],"genders":[],"age_groups":[]}'::jsonb
  ||coalesce((select jsonb_object_agg(k,items) from options),'{}')||jsonb_build_object('price_visible',ctx->'price_visible',
  'availability_filter_enabled',ctx->>'mode'<>'hidden','price',(select erp.portal_range(ctx,min(price),max(price)) from eligible where misses<@array['price']))
 else jsonb_build_object('total',(select count(*) from groups),'has_more',(select count(*)>off::bigint+n from groups),
 'items',coalesce((select jsonb_agg(jsonb_build_object('product_id',g.product,'name',g.name,
 'brand',(select jsonb_build_object('id',id,'name',name) from public.brands where id=g.brand_id),
 'category_id',(select categories[1] from variants where product=g.product limit 1),
 'image_url',(select image_url from public.product_images where product_id=g.product order by is_primary desc,sort_order,id limit 1),
 'price',erp.portal_range(ctx,g.lo,g.hi),'colors',erp.portal_colors(g.product),'variant_count',vv.cnt,
 'single_variant_id',case when vv.cnt=1 then vv.only_id end,'matched_variant_id',g.matched_variant_id,
 'stock',erp.portal_stock(ctx,vv.qty)) order by seq)
 from page g cross join lateral(select count(*) cnt,min(vid) only_id,sum(qty) qty from variants where product=g.product) vv),'[]'))
 end into response;
 return response;
end $$;

create function public.portal_catalog_products(p_branch bigint,p_query jsonb default '{}',p_audience text default 'staff')
 returns jsonb language sql stable security definer set search_path='' as $$
 select erp.portal_catalog(p_branch,p_query,p_audience,false);
$$;
create function public.portal_catalog_facets(p_branch bigint,p_query jsonb default '{}',p_audience text default 'staff')
 returns jsonb language sql stable security definer set search_path='' as $$
 select erp.portal_catalog(p_branch,p_query,p_audience,true);
$$;

create function public.portal_product_details(p_branch bigint,p_product bigint,p_audience text default 'staff')
 returns jsonb language plpgsql stable security definer set search_path='' as $$
declare ctx jsonb:=erp.portal_context(p_branch,p_audience); result jsonb;
begin
 with active as materialized (select * from erp.portal_variants(p_branch,ctx,p_product))
 select jsonb_build_object('product',jsonb_build_object('id',p.id,'name',p.name,'description',p.description,
  'model_code',p.model_code,'brand',(select jsonb_build_object('id',id,'name',name) from public.brands where id=p.brand_id),
  'category',(select jsonb_build_object('id',c.id,'name',c.name) from public.categories c join public.product_categories l
     on l.category_id=c.id where l.product_id=p.id order by l.is_primary desc,c.id limit 1),
  'sports',array(select t.name from public.sports t join public.product_sports j on t.id=j.sport_id where j.product_id=p.id and t.is_active order by t.name,t.id),
  'seasons',array(select t.name from public.seasons t join public.product_seasons j on t.id=j.season_id where j.product_id=p.id and t.is_active order by t.name,t.id),
  'genders',array(select t.name from public.genders t join public.product_genders j on t.id=j.gender_id where j.product_id=p.id and t.is_active order by t.name,t.id),
  'age_groups',array(select t.name from public.age_groups t join public.product_age_groups j on t.id=j.age_group_id where j.product_id=p.id and t.is_active order by t.name,t.id)),
 'colors',erp.portal_colors(p.id),
 'images',array(select jsonb_build_object('url',i.image_url,'alt',i.alt_text,'is_primary',i.is_primary,'product_color_id',i.pc)
   from (select image_url,alt_text,is_primary,sort_order,id,null::bigint pc from public.product_images where product_id=p.id
     union all select image_url,alt_text,is_primary,sort_order,id,product_color_id from public.color_images where product_color_id in (select pc from active)) i
     order by i.is_primary desc,i.sort_order,i.id),
 'sizes',array(select jsonb_build_object('size_id',id,'name',name,'sort_order',coalesce(sort_order,0)) from public.sizes
   where id in (select sz from active) order by sort_order,id),
 'variants',array(select jsonb_build_object('variant_id',v.vid,'sku',v.sku,'product_color_id',v.pc,'size_id',v.sz,
   'barcode',(select barcode from public.barcodes where variant_id=v.vid and is_active order by is_primary desc,id limit 1),
   'selectable',ctx->>'mode'='hidden' or v.qty>0,'stock',erp.portal_stock(ctx,v.qty),
   'price',case when v.price is not null then jsonb_build_object('amount',v.price::text,'currency_id',ctx->'currency_id') end)
   from active v left join public.product_colors pc on pc.id=v.pc left join public.sizes s on s.id=v.sz
   order by pc.name,v.pc,s.sort_order,v.sz,v.vid),
 'materials',array(select jsonb_build_object('name',m.name,'percentage',x.percentage::text)
   from public.product_materials x join public.materials m on m.id=x.material_id where x.product_id=p.id and m.is_active order by x.is_primary desc,m.name),
 'fabrics',array(select jsonb_build_object('fabric_type_id',f.id,'name',f.name,'is_primary',x.is_primary,'notes',x.notes)
   from public.product_fabrics x join public.fabric_types f on f.id=x.fabric_type_id where x.product_id=p.id and f.is_active order by x.is_primary desc,f.name),
 'care',array(select jsonb_build_object('name',c.name,'icon',c.icon,'notes',x.notes)
   from public.product_care_instructions x join public.care_instructions c on c.id=x.care_instruction_id
   where x.product_id=p.id and c.is_active order by x.sort_order,c.id),
 'price_list_id',case when (ctx->>'price_visible')::boolean then ctx->'price_list_id' end,
 'currency',case when (ctx->>'price_visible')::boolean then ctx->'currency' end,
 'other_branches_enabled',p_audience='staff' and ctx->>'mode'<>'hidden' and (ctx->>'other_branches')::boolean
  and erp.has_permission('sales_portal.other_branches')) into result
 from public.products p where p.id=p_product and exists(select from active);
 if result is null then perform erp.portal_rule('PRODUCT_NOT_FOUND'); end if;
 return result;
end $$;

create function public.portal_scan(p_branch bigint,p_barcode text,p_audience text default 'staff')
 returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 perform erp.portal_context(p_branch,p_audience);
 select jsonb_build_object('found',true,'product_id',p.id,'variant_id',v.id,'product_color_id',v.product_color_id,
  'size_id',v.size_id,'barcode',bc.barcode) into result from public.barcodes bc
 join public.product_variants v on v.id=bc.variant_id join public.products p on p.id=v.product_id
 where bc.barcode=btrim(p_barcode) and bc.is_active and v.is_active and p.status='published' order by bc.id limit 1;
 return coalesce(result,'{"found":false}');
end $$;

create function public.portal_branch_stock(p_branch bigint,p_variant bigint)
 returns jsonb language plpgsql stable security definer set search_path='' as $$
declare ctx jsonb:=erp.portal_context(p_branch,'staff');
begin
 perform erp.portal_guard(p_branch,'sales_portal.other_branches');
 if not (ctx->>'other_branches')::boolean then perform erp.portal_rule('OTHER_BRANCHES_DISABLED'); end if;
 return jsonb_build_object('mode',ctx->'mode','branches',array(
  select jsonb_build_object('branch_id',b.id,'branch_name',b.name,'stock',erp.portal_stock(ctx,v.qty))
  from public.branches b cross join lateral erp.portal_variants(b.id,ctx,
   (select product_id from public.product_variants where id=p_variant)) v
  where b.id<>p_branch and b.is_active and ctx->>'mode'<>'hidden' and v.vid=p_variant
  and erp.can_access_branch(b.id,false) order by b.name,b.id));
end $$;

revoke all on function erp.portal_context(bigint,text),erp.portal_stock(jsonb,numeric),erp.portal_variants(bigint,jsonb,bigint),erp.portal_colors(bigint),erp.portal_range(jsonb,numeric,numeric),erp.portal_catalog(bigint,jsonb,text,boolean),
 public.portal_catalog_products(bigint,jsonb,text), public.portal_catalog_facets(bigint,jsonb,text),public.portal_product_details(bigint,bigint,text),public.portal_scan(bigint,text,text),public.portal_branch_stock(bigint,bigint) from public,anon,authenticated;
grant execute on function public.portal_catalog_products(bigint,jsonb,text), public.portal_catalog_facets(bigint,jsonb,text),public.portal_product_details(bigint,bigint,text),public.portal_scan(bigint,text,text),public.portal_branch_stock(bigint,bigint) to authenticated;
