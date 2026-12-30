-- Approved test project. All catalogue fixtures roll back.
begin;
set local lock_timeout='4s';
set local statement_timeout='45s';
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

do $catalog$
declare
  v_branch bigint;
  r_id bigint;
  actor uuid;
  p_id bigint;
  type_id bigint;
  attr bigint;
  care bigint;
  failed text;
  tag text:='b47v189_'||left(replace(gen_random_uuid()::text,'-',''),12);
begin
  select min(id) into v_branch from public.branches;
  insert into public.roles(code,name) values(tag,tag) returning id into r_id;
  insert into public.role_permissions(role_id,permission_id)
    select r_id,p.id from public.permissions p where p.code in ('catalog.manage','masterdata.manage');
  actor:=pg_temp.drawer_actor(r_id,v_branch,null);
  perform pg_temp.drawer_jwt(actor);
  set local role authenticated;
  insert into public.product_types(name,code) values(tag,tag) returning id into type_id;
  insert into public.attributes(name,code,data_type) values(tag,tag,'text') returning id into attr;
  insert into public.product_type_attributes(product_type_id,attribute_id,is_required) values(type_id,attr,true);
  insert into public.products(name,slug,product_type_id) values(tag,tag,type_id) returning id into p_id;
  begin
    insert into public.product_colors(product_id,name) values(p_id,tag||' unique'),(p_id,tag||' duplicate'),(p_id,tag||' duplicate');
    raise exception 'Duplicate in a three-row batch was accepted';
  exception when unique_violation then
    get stacked diagnostics failed=constraint_name;
    if failed is distinct from 'ux_product_colors_name' then raise; end if;
  end;
  if exists(select 1 from public.product_colors c where c.product_id=p_id) then raise exception 'Rejected batch inserted partial rows'; end if;

  if not exists(select 1 from public.v_product_type_attribute_defs d where d.product_type_id=type_id
        and d.kind='attribute' and d.item_id=attr and d.data_type='text' and d.is_required)
     or not exists(select 1 from public.product_missing_required(p_id) m where m.kind='attribute' and m.item_id=attr) then
    raise exception 'Attribute definition or missing requirement did not reflect the exact type';
  end if;
  insert into public.product_attribute_values(product_id,attribute_id,value_text) values(p_id,attr,'first');
  update public.products set status='published' where id=p_id;
  update public.product_attribute_values set value_text='second' where product_id=p_id and attribute_id=attr;
  if not found then raise exception 'Authorized edit on a published item lost its row'; end if;
  begin
    update public.product_attribute_values set value_text=null,value_number=2 where product_id=p_id and attribute_id=attr;
    raise exception 'Wrong value type updated a published item';
  exception when sqlstate 'ERP27' then null;
  end;
  select id into strict care from public.care_instructions where is_active order by id limit 1;
  insert into public.product_care_instructions(product_id,care_instruction_id,sort_order,notes)
    values(p_id,care,0,'Synthetic care note');
  if not exists(select 1 from public.product_care_instructions l join public.care_instructions ci on ci.id=l.care_instruction_id
       where l.product_id=p_id and ci.id=care and ci.is_active and l.notes='Synthetic care note')
     or exists(select 1 from public.product_missing_required(p_id))
     or (select value_text from public.product_attribute_values where product_id=p_id and attribute_id=attr) is distinct from 'second'
     or (select status from public.products where id=p_id) is distinct from 'published' then
    raise exception 'Published value or care readback failed';
  end if;
  reset role;
end $catalog$;
select 'B47_BATCH_ATTRIBUTE_AND_CARE_PASS' as outcome;
rollback;
