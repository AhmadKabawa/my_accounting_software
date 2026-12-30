-- Test-project SQL fixture for catalog ratio triggers. All fixture rows roll back.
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
do $ratios$
declare
  actor text := current_setting('closeout.b47_actor');
  tag text := current_setting('closeout.b47_prefix');
  type_id bigint;
  p_id bigint;
  c_id bigint;
  empty_c_id bigint;
  color_ids bigint[];
  material_ids bigint[];
begin
  perform set_config('request.jwt.claim.sub',actor,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  select id into strict type_id from public.product_types order by id limit 1;
  color_ids:=array(select id from public.colors where is_active order by id limit 2);
  material_ids:=array(select id from public.materials where is_active order by id limit 2);
  if cardinality(color_ids)<>2 or cardinality(material_ids)<>2 then
    raise exception 'Two active colors and materials are required';
  end if;
  p_id:=(public.create_product_draft(jsonb_build_object('name',tag,'slug',tag,'product_type_id',type_id),
    '[]','{}',false,false)->>'product_id')::bigint;
  insert into public.product_colors(product_id,name) values(p_id,tag) returning id into c_id;
  insert into public.product_colors(product_id,name) values(p_id,tag||'empty') returning id into empty_c_id;

  insert into public.product_color_components(product_color_id,color_id,percentage,is_primary)
    values(c_id,color_ids[1],60,true),(c_id,color_ids[2],40,false);
  insert into public.product_materials(product_id,material_id,percentage,is_primary)
    values(p_id,material_ids[1],60,true),(p_id,material_ids[2],40,false);
  set constraints all immediate;
  begin
    insert into public.product_color_components(product_color_id,color_id,percentage,is_primary)
      values(empty_c_id,color_ids[1],60,true);
    raise exception 'A row committed alone with incomplete color percentages';
  exception when sqlstate 'ERP22' then null;
  end;
  begin
    update public.product_color_components set part_name='test' where product_color_id=c_id and color_id=color_ids[2];
    raise exception 'Color components mixed a named part and an unnamed part';
  exception when sqlstate 'ERP22' then null;
  end;
  begin
    update public.product_materials set percentage=65 where product_id=p_id and material_id=material_ids[1];
    raise exception using errcode='ZZ001',message='Invalid materials ratio accepted';
  exception when sqlstate 'P0001' then null;
  end;
  set constraints all deferred;
  update public.product_materials set percentage=70 where product_id=p_id and material_id=material_ids[1];
  update public.product_materials set percentage=30 where product_id=p_id and material_id=material_ids[2];
  set constraints all immediate;

  if (select sum(percentage) from public.product_materials where product_id=p_id) is distinct from 100
     or (select sum(percentage) from public.product_color_components where product_color_id=c_id) is distinct from 100
     or exists(select 1 from public.product_color_components where product_color_id=empty_c_id)
     or exists(select 1 from public.product_color_components where product_color_id=c_id and part_name is not null) then
    raise exception 'Rejected operations changed ratio or left a component';
  end if;
end $ratios$;
reset role;
select 'B47_COMPONENT_MATERIAL_RATIO_PASS' as outcome;
rollback;
