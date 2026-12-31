-- mgtkjmkaydqrugvhplci test only. New draft, no replacement or removal sections.
begin;
set local statement_timeout='20s';
set local lock_timeout='2s';
do $matrix$
declare
  actor uuid; type_id bigint; item bigint; rev timestamptz; c1 bigint; c2 bigint;
  tag text:='mat47_'||left(replace(gen_random_uuid()::text,'-',''),15);
  a jsonb; b jsonb; saved jsonb; duplicate_name text; target text;
begin
  select u.id into strict actor from public.users u join public.user_roles ur on ur.user_id=u.id
    join public.roles r on r.id=ur.role_id
    where r.code='SUPER_ADMIN' and r.is_active and u.is_active order by u.id limit 1;
  perform set_config('request.jwt.claim.sub',actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  set local role authenticated;
  select t.id into strict type_id from public.product_types t
    where not exists(select from public.product_type_option_sets o where o.product_type_id=t.id and o.is_required)
    order by t.id limit 1;
  insert into public.products(name,slug,product_type_id) values(tag,tag,type_id) returning id,updated_at into item,rev;
  insert into public.product_colors(product_id,name) values(item,tag||'A') returning id into c1;
  insert into public.product_colors(product_id,name) values(item,tag||'B') returning id into c2;
  set constraints all immediate;

  a:=jsonb_build_object('temp_id','a','sku',upper(tag)||'A','product_color_id',c1,'is_default',true);
  foreach target in array array['product_variants_sku_key','product_variants_product_id_variant_key_key'] loop
    b:=jsonb_build_object('temp_id','b','sku',upper(tag)||case when target='product_variants_sku_key' then 'A' else 'B' end,
      'product_color_id',case when target='product_variants_sku_key' then c2 else c1 end);
    begin
      perform public.save_product_definition_full(item,rev,jsonb_build_object('variants',jsonb_build_array(a,b)));
      raise exception 'Duplicate variant accepted';
    exception when unique_violation then
      get stacked diagnostics duplicate_name=constraint_name;
      if duplicate_name is distinct from target then raise exception 'Unexpected uniqueness check'; end if;
    end;
    if exists(select from public.product_variants where product_id=item)
      or (select updated_at from public.products where id=item) is distinct from rev then
      raise exception 'Rejected batch left partial state';
    end if;
  end loop;

  b:=jsonb_build_object('temp_id','b','sku',upper(tag)||'B','product_color_id',c2);
  saved:=public.save_product_definition_full(item,rev,jsonb_build_object('variants',jsonb_build_array(a,b)));
  if (select count(*) from public.product_variants where product_id=item)<>2
    or not exists(select from public.product_variants where product_id=item and id=(saved#>>'{variant_id_map,a}')::bigint
      and is_default and variant_key='s0|c'||c1||'|o0' and unit_id is null)
    or not exists(select from public.product_variants where product_id=item and id=(saved#>>'{variant_id_map,b}')::bigint
      and not is_default and variant_key='s0|c'||c2||'|o0' and unit_id is null)
    then raise exception 'Variant map or generated values mismatch'; end if;
  reset role;
end $matrix$;
select 'B47_MATRIX_SKU_KEY_ATOMICITY_AND_RETRY_PASS' as outcome;
rollback;
