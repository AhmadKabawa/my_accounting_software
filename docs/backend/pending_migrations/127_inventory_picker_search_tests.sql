-- Run candidate and this fixture in a transaction ending in ROLLBACK.
create function pg_temp.drawer_actor(p_role bigint,p_branch bigint,p_terminal bigint)
returns uuid language plpgsql as $$
declare
  actor uuid:=gen_random_uuid();
  tag text:='pos-drawer-'||actor::text;
  party_id bigint;
  employee_id bigint;
begin
  insert into auth.users(id,email,aud,role)
  values(actor,tag||'@example.invalid','authenticated','authenticated');
  insert into public.parties(party_type,name) values('PERSON',tag) returning id into party_id;
  insert into public.employees(party_id,branch_id) values(party_id,p_branch) returning id into employee_id;
  insert into public.users(id,employee_id,username,email)
  values(actor,employee_id,'td_'||replace(actor::text,'-',''),tag||'@example.invalid');
  insert into public.user_roles(user_id,role_id) values(actor,p_role);
  insert into public.user_branch_access(user_id,branch_id,can_view,can_operate)
  values(actor,p_branch,true,true);
  if p_terminal is not null then
    insert into public.user_pos_terminals(user_id,pos_terminal_id,is_default)
    values(actor,p_terminal,true);
  end if;
  return actor;
end $$;

create function pg_temp.drawer_jwt(p_actor uuid) returns void language sql as $$
  select set_config('request.jwt.claim.sub',p_actor::text,true),
    set_config('request.jwt.claims',jsonb_build_object('sub',p_actor,'role','authenticated')::text,true)
$$;

do $picker$
declare
  v_branch bigint;
  outside_branch bigint;
  wh bigint;
  type_id bigint;
  view_role bigint;
  no_view_role bigint;
  actor uuid;
  outsider uuid;
  denied uuid;
  tag text:='inv127_'||left(replace(gen_random_uuid()::text,'-',''),12);
  first_variant bigint;
  late_variant bigint;
  p_id bigint;
  next_variant bigint;
  result_id bigint;
begin
  select w.branch_id,w.id into strict v_branch,wh from public.warehouses w
    where w.is_active and w.branch_id is not null order by w.id limit 1;
  select min(b.id) into outside_branch from public.branches b where b.id<>v_branch;
  if outside_branch is null then raise exception 'An outside branch is required'; end if;

  insert into public.roles(code,name) values(tag,tag) returning id into view_role;
  insert into public.roles(code,name) values(tag||'_deny',tag||'_deny') returning id into no_view_role;
  insert into public.role_permissions(role_id,permission_id)
    select view_role,p.id from public.permissions p where p.code in ('inventory.view','catalog.manage');
  actor:=pg_temp.drawer_actor(view_role,v_branch,null);
  outsider:=pg_temp.drawer_actor(view_role,outside_branch,null);
  denied:=pg_temp.drawer_actor(no_view_role,v_branch,null);
  perform pg_temp.drawer_jwt(actor);
  set local role authenticated;

  select p.id into strict type_id from public.product_types p
    where not exists(select 1 from public.product_type_option_sets s where s.product_type_id=p.id and s.is_required)
    order by p.id limit 1;
  with products as (
    insert into public.products(name,slug,product_type_id)
    select tag||'_item_'||lpad(n::text,3,'0'),tag||'_item_'||lpad(n::text,3,'0'),type_id
    from generate_series(1,105) t(n) order by n
    returning id,slug
  )
  insert into public.product_variants(product_id,sku)
    select id,upper(slug) from products order by id;
  set constraints all immediate;
  select min(v.id),max(v.id) into first_variant,late_variant
    from public.product_variants v join public.products p on p.id=v.product_id
    where strpos(p.name,tag)=1;
  select v.product_id into strict p_id from public.product_variants v where v.id=late_variant;
  insert into public.barcodes(variant_id,barcode,barcode_type,is_primary)
    values(late_variant,upper(tag)||'BARCODE','CODE128',true);

  select id into strict result_id from public.search_inventory_picker_variants(wh,tag,null,null,null,1);
  select id into strict next_variant from public.search_inventory_picker_variants(wh,tag,null,null,first_variant,1);
  if result_id is distinct from first_variant or next_variant<=first_variant
     or (select count(*) from public.search_inventory_picker_variants(wh,tag,null,null,null,100))<>100
     or (select id from public.search_inventory_picker_variants(wh,tag,array[late_variant],null,null,1)) is distinct from late_variant
     or (select id from public.search_inventory_picker_variants(wh,tag||'barcode',null,null,null,1)) is distinct from late_variant
     or (select id from public.search_inventory_picker_variants(wh,tag,null,p_id,null,1)) is distinct from late_variant
     or exists(select 1 from public.search_inventory_picker_variants(wh,tag,array[]::bigint[]))
     or exists(select 1 from public.search_inventory_picker_variants(wh,'%',array[late_variant])) then
    raise exception 'Filtering before pagination, stable cursor, barcode or literal search failed';
  end if;
  begin
    perform 1 from public.search_inventory_picker_variants(wh,tag,p_limit=>101);
    raise exception 'Oversized page was accepted';
  exception when sqlstate 'ERP22' then null;
  end;
  reset role;

  perform pg_temp.drawer_jwt(outsider);
  set local role authenticated;
  begin
    perform 1 from public.search_inventory_picker_variants(wh,tag);
    raise exception 'Outside branch could read the warehouse picker';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;
  perform pg_temp.drawer_jwt(denied);
  set local role authenticated;
  begin
    perform 1 from public.search_inventory_picker_variants(wh,tag);
    raise exception 'Actor without inventory permission could read picker';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;
end $picker$;
select 'INVENTORY_PICKER_127_PASS' as outcome;
