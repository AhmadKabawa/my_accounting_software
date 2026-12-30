-- Run after the candidate in an outer transaction ending with ROLLBACK.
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

do $codes$
declare
  v_branch bigint;
  perm bigint;
  no_perm bigint;
  actor uuid;
  denied uuid;
  customer_one text;
  customer_two text;
  supplier_one text;
  saved jsonb;
  tag text:='party128_'||left(replace(gen_random_uuid()::text,'-',''),14);
begin
  select min(id) into v_branch from public.branches;
  if v_branch is null then raise exception 'Test branch required'; end if;
  insert into public.roles(code,name) values(tag,tag) returning id into perm;
  insert into public.roles(code,name) values(tag||'_deny',tag||'_deny') returning id into no_perm;
  insert into public.role_permissions(role_id,permission_id)
    select perm,p.id from public.permissions p where p.code in ('parties.manage','parties.view');
  actor:=pg_temp.drawer_actor(perm,v_branch,null);
  denied:=pg_temp.drawer_actor(no_perm,v_branch,null);
  perform pg_temp.drawer_jwt(actor);
  set local role authenticated;

  if not exists(select 1 from public.customers where customer_code='CUS-1') then
    perform public.save_party_role(null,jsonb_build_object('name',tag||'_old','party_type','PERSON'),
      'CUSTOMER',null,jsonb_build_object('customer_code','CUS-1'),null);
  end if;
  customer_one:=public.suggest_party_role_code('customer');
  customer_two:=public.suggest_party_role_code('CUSTOMER');
  supplier_one:=public.suggest_party_role_code('SUPPLIER');
  if customer_one !~ '^CUS-[0-9]+$' or customer_two !~ '^CUS-[0-9]+$'
     or supplier_one !~ '^SUP-[0-9]+$' or customer_one=customer_two
     or customer_one='CUS-1' or customer_two='CUS-1'
     or exists(select 1 from public.suppliers where supplier_code=supplier_one) then
    raise exception 'Suggestions did not match the sequence and existing-code contract';
  end if;

  saved:=public.save_party_role(null,jsonb_build_object('name',tag||'_new','party_type','PERSON'),
      'CUSTOMER',null,jsonb_build_object('customer_code',customer_one),null);
  if not exists(select 1 from public.customers where id=(saved->>'role_id')::bigint and customer_code=customer_one) then
    raise exception 'Existing save did not accept the suggested code';
  end if;
  saved:=public.save_party_role(null,jsonb_build_object('name',tag||'_supplier','party_type','PERSON'),
      'SUPPLIER',null,jsonb_build_object('supplier_code',supplier_one),null);
  if not exists(select 1 from public.suppliers where id=(saved->>'role_id')::bigint and supplier_code=supplier_one) then
    raise exception 'Existing save did not accept the suggested supplier code';
  end if;
  begin
    perform public.suggest_party_role_code('OWNER');
    raise exception 'An unsupported role received a suggestion';
  exception when sqlstate 'ERP22' then null;
  end;
  reset role;
  perform pg_temp.drawer_jwt(denied);
  set local role authenticated;
  begin
    perform public.suggest_party_role_code('CUSTOMER');
    raise exception 'Actor without parties.manage received a suggestion';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;
end $codes$;
select 'PARTY_CODE_SUGGESTION_128_PASS' as outcome;
