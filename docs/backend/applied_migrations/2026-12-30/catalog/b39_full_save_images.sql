-- mgtkjmkaydqrugvhplci test only. Uses existing objects without writing Storage.
-- Runs in a transaction with temporary metadata changes and no removals.
begin;
set local statement_timeout='15s';
set local lock_timeout='2s';
do $images$
declare
  actor uuid; item bigint; other_item bigint; shade bigint; rev timestamptz;
  product_path text; color_path text; input jsonb; saved jsonb; mode text; section text;
begin
  select u.id into strict actor from public.users u join public.user_roles ur on ur.user_id=u.id
    join public.roles r on r.id=ur.role_id
    where r.code='SUPER_ADMIN' and r.is_active and u.is_active order by u.id limit 1;
  select p.id,o.name into strict item,product_path from storage.objects o
    join public.products p on o.name ~* ('^products/'||p.id||'/[0-9a-f-]{36}\.(jpg|jpeg|png|webp)$')
    where o.bucket_id='product-images' and not exists(select from public.product_images i where i.image_url=o.name)
    order by o.id limit 1;
  select c.product_id,c.id,o.name into strict other_item,shade,color_path from storage.objects o
    join public.product_colors c on o.name ~* ('^colors/'||c.id||'/[0-9a-f-]{36}\.(jpg|jpeg|png|webp)$')
    where o.bucket_id='product-images' and not exists(select from public.color_images i where i.image_url=o.name)
    order by o.id limit 1;
  perform set_config('request.jwt.claim.sub',actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  set local role authenticated;
  foreach mode in array array['product','color'] loop
    if mode='product' then
      section:='product_images';
      input:=jsonb_build_object('temp_id','one','path',product_path);
    else
      item:=other_item;
      section:='color_images';
      input:=jsonb_build_object('temp_id','one','path',color_path,'product_color_id',shade);
    end if;
    select updated_at into strict rev from public.products where id=item;
    begin
      perform public.save_product_definition_full(item,rev,jsonb_build_object(section,jsonb_build_array(
        input,input||jsonb_build_object('temp_id','two','path',case mode when 'product' then color_path else product_path end))));
      raise exception 'Cross-folder metadata accepted';
    exception when sqlstate 'ERP22' then null;
    end;
    if (mode='product' and exists(select from public.product_images where image_url=product_path))
      or (mode='color' and exists(select from public.color_images where image_url=color_path))
      or (select updated_at from public.products where id=item) is distinct from rev then
      raise exception 'Rejected batch left image metadata or changed product revision';
    end if;
    saved:=public.save_product_definition_full(item,rev,jsonb_build_object(section,jsonb_build_array(input)));
    if (mode='product' and not exists(select from public.product_images where product_id=item
        and image_url=product_path and id=(saved#>>'{product_image_id_map,one}')::bigint))
      or (mode='color' and not exists(select from public.color_images where product_color_id=shade
        and image_url=color_path and id=(saved#>>'{color_image_id_map,one}')::bigint))
      or saved->'storage_cleanup_paths' is distinct from '[]'::jsonb then
      raise exception 'Image readback or cleanup contract mismatch';
    end if;
  end loop;
  reset role;
  if (select count(*) from storage.objects where bucket_id='product-images' and name in (product_path,color_path))<>2
    then raise exception 'Original objects unavailable'; end if;
end $images$;
select 'B39_FULL_SAVE_IMAGES_ATOMIC_RETRY_PASS' as outcome;
rollback;
