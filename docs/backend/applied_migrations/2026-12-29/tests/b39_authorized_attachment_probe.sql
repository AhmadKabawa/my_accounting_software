-- Approved test project only. Use existing unlinked Storage objects and rollback metadata attachments.
begin;
set local lock_timeout='4s';
set local statement_timeout='35s';
do $setup$
declare
  a uuid := gen_random_uuid();
  fixture text := 'b47'||left(replace(a::text,'-',''),16);
  fixture_role bigint;
  fixture_party bigint;
  fixture_employee bigint;
  fixture_branch bigint;
begin
  select min(id) into fixture_branch from public.branches;
  insert into public.roles(code,name) values(fixture,fixture) returning id into fixture_role;
  insert into public.role_permissions(role_id,permission_id)
    select fixture_role,id from public.permissions where code='catalog.manage';
  insert into auth.users(id,email,aud,role) values(a,fixture||'@example.invalid','authenticated','authenticated');
  insert into public.parties(party_type,name) values('PERSON',fixture) returning id into fixture_party;
  insert into public.employees(party_id,branch_id,employee_code)
    values(fixture_party,fixture_branch,fixture) returning id into fixture_employee;
  insert into public.users(id,employee_id,username,email) values(a,fixture_employee,fixture,fixture||'@example.invalid');
  insert into public.user_roles(user_id,role_id) values(a,fixture_role);
  perform set_config('closeout.b47_actor',a::text,true);
  perform set_config('closeout.b47_prefix',fixture,true);
end $setup$;


do $attachment$
<<probe>>
declare
  actor text := current_setting('closeout.b47_actor');
  product_id bigint;
  color_id bigint;
  product_path text;
  color_path text;
  other_product bigint;
  other_color bigint;
  attached_product jsonb;
  attached_color jsonb;
begin
  select p.id,o.name into strict product_id,product_path
    from storage.objects o join public.products p on o.name ~* (
      '^products/'||p.id||'/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.(jpg|jpeg|png|webp)$')
    where o.bucket_id='product-images'
      and not exists(select 1 from public.product_images i where i.product_id=p.id and i.image_url=o.name)
    order by o.id limit 1;

  select c.id,o.name into strict color_id,color_path
    from storage.objects o join public.product_colors c on o.name ~* (
      '^colors/'||c.id||'/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.(jpg|jpeg|png|webp)$')
    where o.bucket_id='product-images'
      and not exists(select 1 from public.color_images i where i.product_color_id=c.id and i.image_url=o.name)
    order by o.id limit 1;
  select min(id) into other_product from public.products where id<>product_id;
  select min(id) into other_color from public.product_colors where id<>color_id;
  if other_product is null or other_color is null then raise exception 'Secondary test targets required'; end if;

  perform set_config('request.jwt.claim.sub',actor,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  set local role authenticated;
  attached_product:=public.attach_product_image(product_id,product_path,'front',' rollback-only test ',false,null);
  attached_color:=public.attach_color_image(color_id,color_path,'detail',' rollback-only test ',false,null);
  if not exists(select 1 from public.product_images i where i.id=(attached_product->>'image_id')::bigint
      and i.product_id=probe.product_id and i.image_url=probe.product_path and i.image_type='front' and not i.is_primary
      and i.alt_text='rollback-only test')
    or not exists(select 1 from public.color_images i where i.id=(attached_color->>'image_id')::bigint
      and i.product_color_id=probe.color_id and i.image_url=probe.color_path and i.image_type='detail' and not i.is_primary
      and i.alt_text='rollback-only test') then
    raise exception 'Authorized attachment did not persist expected metadata';
  end if;
  begin
    perform public.attach_product_image(product_id,product_path);
    raise exception 'Duplicate product attachment was accepted';
  exception when sqlstate 'ERP22' then null;
  end;
  begin
    perform public.attach_color_image(color_id,color_path);
    raise exception 'Duplicate color attachment was accepted';
  exception when sqlstate 'ERP22' then null;
  end;
  begin
    perform public.attach_product_image(other_product,product_path);
    raise exception 'Cross-entity product path was accepted';
  exception when sqlstate 'ERP22' then null;
  end;
  begin
    perform public.attach_color_image(other_color,color_path);
    raise exception 'Cross-entity color path was accepted';
  exception when sqlstate 'ERP22' then null;
  end;
  reset role;
end $attachment$;

select 'B39_AUTHORIZED_ATTACHMENT_AND_PATH_SCOPE_PASS' as outcome;
rollback;
