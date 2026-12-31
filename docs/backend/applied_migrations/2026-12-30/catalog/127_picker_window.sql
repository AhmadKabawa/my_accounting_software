-- mgtkjmkaydqrugvhplci test only. Sequence gaps are possible. No auth writes.
begin;
set local statement_timeout='25s';
set local lock_timeout='2s';
do $picker$
declare
  actor uuid; wh bigint; type_id bigint; tag text:='inv127_'||left(replace(gen_random_uuid()::text,'-',''),14);
  target bigint; target_product bigint; first_page bigint[]; last_page bigint[];
  started timestamptz; elapsed_ms numeric; barcode_ms numeric;
begin
  select u.id into strict actor from public.users u join public.user_roles ur on ur.user_id=u.id
    join public.roles r on r.id=ur.role_id
    where r.code='SUPER_ADMIN' and r.is_active and u.is_active order by u.id limit 1;
  select w.id into strict wh from public.warehouses w where w.is_active order by w.id limit 1;
  perform set_config('request.jwt.claim.sub',actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  set local role authenticated;
  select t.id into strict type_id from public.product_types t
    where not exists(select from public.product_type_option_sets o where o.product_type_id=t.id and o.is_required)
    order by t.id limit 1;
  with fixture as (
    insert into public.products(name,slug,product_type_id)
    select tag||i,tag||i,type_id from generate_series(1,105) n(i) returning id,slug
  )
  insert into public.product_variants(product_id,sku) select id,upper(slug) from fixture order by id;
  set constraints all immediate;
  select v.id,v.product_id into strict target,target_product from public.product_variants v
    where starts_with(v.sku,upper(tag)) order by v.id desc limit 1;
  insert into public.barcodes(variant_id,barcode,barcode_type,is_primary)
    values(target,upper(tag)||'TEST','CODE128',true);

  started:=clock_timestamp();
  select array_agg(id) into first_page from public.search_inventory_picker_variants(wh,tag,p_limit=>100);
  elapsed_ms:=round(extract(epoch from clock_timestamp()-started)*1000,3);
  select array_agg(id) into last_page from public.search_inventory_picker_variants(wh,tag,p_after_id=>first_page[100]);
  if cardinality(first_page) is distinct from 100 or cardinality(last_page) is distinct from 5
    or first_page||last_page is distinct from (select array_agg(id order by id) from public.product_variants v
      where starts_with(v.sku,upper(tag))) then raise exception 'Incorrect cursor windows'; end if;

  started:=clock_timestamp();
  if (select id from public.search_inventory_picker_variants(wh,tag||'test',p_limit=>1)) is distinct from target
    then raise exception 'Barcode lost before filtering'; end if;
  barcode_ms:=round(extract(epoch from clock_timestamp()-started)*1000,3);
  if (select id from public.search_inventory_picker_variants(wh,tag,array[target],p_limit=>1)) is distinct from target
    or (select id from public.search_inventory_picker_variants(wh,tag,null,target_product,p_limit=>1)) is distinct from target
    or exists(select from public.search_inventory_picker_variants(wh,tag,'{}'))
    or exists(select from public.search_inventory_picker_variants(wh,'%',array[target]))
    then raise exception 'Picker filter failure'; end if;
  begin
    perform 1 from public.search_inventory_picker_variants(wh,tag,p_limit=>101);
    raise exception 'Oversized limit accepted';
  exception when sqlstate 'ERP22' then null;
  end;
  begin
    perform 1 from public.search_inventory_picker_variants(-1,tag);
    raise exception 'Nonexistent warehouse accepted';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;
  perform set_config('closeout.metrics',jsonb_build_object('page_ms',elapsed_ms,'barcode_ms',barcode_ms)::text,true);
end $picker$;
select current_setting('closeout.metrics')::jsonb as passed;
rollback;
