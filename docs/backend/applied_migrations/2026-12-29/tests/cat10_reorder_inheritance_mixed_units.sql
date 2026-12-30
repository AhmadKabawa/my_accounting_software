-- Approved test database only. This fixture exercises deployed RPCs without installing migrations.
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

do $reorder$
declare
  v_branch bigint;
  wh bigint;
  role_id bigint;
  actor uuid;
  p_id bigint;
  type_id bigint;
  unit_one bigint;
  unit_two bigint;
  first_variant bigint;
  same_variant bigint;
  different_variant bigint;
  same_color bigint;
  other_color bigint;
  revision_before bigint;
  req jsonb;
  state jsonb;
  hint_text text;
  tag text:='cat117_'||left(replace(gen_random_uuid()::text,'-',''),14);
begin
  select w.branch_id,w.id into strict v_branch,wh from public.warehouses w
  where w.branch_id is not null and w.is_active and w.warehouse_type<>'DAMAGED' order by w.id limit 1;
  select min(id),max(id) into unit_one,unit_two from public.units;
  if unit_one is null or unit_one=unit_two then raise exception 'Fixture requires two units'; end if;
  insert into public.roles(code,name) values(tag,tag) returning id into role_id;
  insert into public.role_permissions(role_id,permission_id)
    select role_id,p.id from public.permissions p where p.code in ('catalog.manage','inventory.view');
  actor:=pg_temp.drawer_actor(role_id,v_branch,null);
  perform pg_temp.drawer_jwt(actor);
  set local role authenticated;

  select p.id into strict type_id from public.product_types p
  where not exists(select 1 from public.product_type_option_sets s where s.product_type_id=p.id and s.is_required)
  order by p.id limit 1;
  insert into public.products(name,slug,product_type_id) values(tag,tag,type_id) returning id into p_id;
  insert into public.product_variants(product_id,sku,unit_id) values(p_id,upper(tag)||'A',unit_one) returning id into first_variant;
  set constraints all immediate;
  req:=jsonb_build_object('request_id',gen_random_uuid(),'product_id',p_id,
    'warehouses',jsonb_build_array(jsonb_build_object('warehouse_id',wh,'expected_revision',0)),
    'default',jsonb_build_object('unit_id',unit_one,'min_quantity','3','reorder_quantity','5'));
  perform public.save_product_reorder_policy(req);

  insert into public.product_colors(product_id,name) values(p_id,tag||'same') returning id into same_color;
  insert into public.product_colors(product_id,name) values(p_id,tag||'other') returning id into other_color;
  insert into public.product_variants(product_id,product_color_id,sku,unit_id)
    values(p_id,same_color,upper(tag)||'B',unit_one) returning id into same_variant;
  insert into public.product_variants(product_id,product_color_id,sku,unit_id)
    values(p_id,other_color,upper(tag)||'C',unit_two) returning id into different_variant;
  state:=public.get_product_reorder_policy(jsonb_build_object('product_id',p_id,'warehouse_id',wh));
  revision_before:=(state#>>'{policy,revision}')::bigint;
  if (state->>'mixed_units')::boolean is distinct from true
     or not exists(select 1 from jsonb_array_elements(state#>'{policy,variants}') v
                   where (v->>'variant_id')::bigint=first_variant and v->>'source'='default')
     or not exists(select 1 from jsonb_array_elements(state#>'{policy,variants}') v
                   where (v->>'variant_id')::bigint=same_variant and v->>'source'='default'
                     and (v->>'min_quantity')::numeric=3 and (v->>'reorder_quantity')::numeric=5)
     or not exists(select 1 from jsonb_array_elements(state#>'{policy,variants}') v
                   where (v->>'variant_id')::bigint=different_variant and v->>'source'='unit_mismatch'
                     and v->>'min_quantity' is null) then
    raise exception 'New variant inheritance or mixed-unit isolation failed';
  end if;
  begin
    perform public.save_product_reorder_policy(req||jsonb_build_object('request_id',gen_random_uuid(),
      'warehouses',jsonb_build_array(jsonb_build_object('warehouse_id',wh,'expected_revision',revision_before))));
    raise exception 'A mixed-unit product accepted another default';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics hint_text=pg_exception_hint;
    if hint_text is distinct from 'REORDER_MIXED_UNITS' then raise; end if;
  end;
  if public.get_product_reorder_policy(jsonb_build_object('product_id',p_id,'warehouse_id',wh)) is distinct from state then
    raise exception 'Rejected mixed-unit save changed the policy';
  end if;
  reset role;
end $reorder$;
select 'CAT10_REORDER_INHERITANCE_AND_MIXED_UNITS_PASS' as outcome;
rollback;
