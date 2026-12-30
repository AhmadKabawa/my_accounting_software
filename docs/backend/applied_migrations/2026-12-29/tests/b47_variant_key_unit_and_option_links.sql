-- Deployed catalog schema, approved test project, rollback-only.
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

set local role authenticated;
do $variant$
declare
  actor text := current_setting('closeout.b47_actor');
  tag text := current_setting('closeout.b47_prefix');
  type_id bigint;
  product_id bigint;
  other_product bigint;
  color_id bigint;
  other_color bigint;
  unit_value bigint;
  size_value bigint;
  returned_key text;
  returned_unit bigint;
  failed_constraint text;
begin
  perform set_config('request.jwt.claim.sub',actor,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  select t.id into strict type_id from public.product_types t
    where not exists (select 1 from public.product_type_option_sets s where s.product_type_id=t.id and s.is_required)
    order by t.id limit 1;
  select id into strict unit_value from public.units order by id limit 1;
  select id into strict size_value from public.sizes order by id limit 1;
  product_id:=(public.create_product_draft(
    jsonb_build_object('name',tag,'slug',tag,'product_type_id',type_id),'[]','{}',false,false)->>'product_id')::bigint;
  other_product:=(public.create_product_draft(
    jsonb_build_object('name',tag||'other','slug',tag||'other','product_type_id',type_id),'[]','{}',false,false)->>'product_id')::bigint;
  insert into public.product_colors(product_id,name) values(product_id,tag) returning id into color_id;
  insert into public.product_colors(product_id,name) values(other_product,tag) returning id into other_color;

  insert into public.product_variants(product_id,product_color_id,sku)
    values(product_id,color_id,upper(tag)||'A') returning variant_key,unit_id into returned_key,returned_unit;
  if returned_key is distinct from ('s0|c'||color_id||'|o0') or returned_unit is not null then
    raise exception 'Expected server-computed key and an allowed null unit';
  end if;

  insert into public.product_variants(product_id,product_color_id,sku,variant_key,unit_id)
    values(other_product,other_color,upper(tag)||'B','client-placeholder',unit_value)
    returning variant_key,unit_id into returned_key,returned_unit;
  if returned_key is distinct from ('s0|c'||other_color||'|o0') or returned_unit is distinct from unit_value then
    raise exception 'Expected the server to replace the supplied key and retain the unit';
  end if;

  begin
    insert into public.product_variants(product_id,product_color_id,sku)
      values(product_id,other_color,upper(tag)||'C');
    raise exception 'A variant accepted another product color';
  exception when foreign_key_violation then
    get stacked diagnostics failed_constraint=constraint_name;
    if failed_constraint is distinct from 'fk_pv_color' then raise; end if;
  end;
  begin
    insert into public.product_variants(product_id,size_id,sku)
      values(product_id,size_value,upper(tag)||'D');
    raise exception 'A variant accepted a size absent from its product';
  exception when foreign_key_violation then
    get stacked diagnostics failed_constraint=constraint_name;
    if failed_constraint is distinct from 'fk_pv_size' then raise; end if;
  end;
  if exists(select 1 from public.product_variants where sku in (upper(tag)||'C',upper(tag)||'D')) then
    raise exception 'Rejected variant links left a row';
  end if;
end $variant$;
set constraints all immediate;
reset role;
select 'B47_VARIANT_KEY_UNIT_AND_LINK_SCOPE_PASS' as outcome;
rollback;
