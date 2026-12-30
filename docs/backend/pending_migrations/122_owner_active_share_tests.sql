-- Run after the candidate in an outer transaction that ends with ROLLBACK.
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

do $active_share$
declare
  base_branch bigint;
  other_branch bigint;
  owner_role bigint;
  accounting_role bigint;
  denied_role bigint;
  owner_actor uuid;
  accounting_actor uuid;
  denied_actor uuid;
  tag text:='owneragg_'||left(replace(gen_random_uuid()::text,'-',''),12);
  i integer;
  person bigint;
  before_total numeric;
  before_missing bigint;
  got jsonb;
begin
  select min(id),max(id) into base_branch,other_branch from public.branches;
  if base_branch is null or base_branch=other_branch then raise exception 'Two test branches required'; end if;
  select coalesce(sum(ownership_percentage),0),count(*) filter (where ownership_percentage is null)
    into before_total,before_missing from public.owners where is_active;

  insert into public.roles(code,name) values(tag||'_owner',tag) returning id into owner_role;
  insert into public.roles(code,name) values(tag||'_account',tag) returning id into accounting_role;
  insert into public.roles(code,name) values(tag||'_deny',tag) returning id into denied_role;
  insert into public.role_permissions(role_id,permission_id)
    select owner_role,id from public.permissions where code='owner.transactions'
    union all select accounting_role,id from public.permissions where code='accounting.view'
    union all select denied_role,id from public.permissions where code='parties.view';
  owner_actor:=pg_temp.drawer_actor(owner_role,base_branch,null);
  accounting_actor:=pg_temp.drawer_actor(accounting_role,other_branch,null);
  denied_actor:=pg_temp.drawer_actor(denied_role,base_branch,null);

  for i in 1..104 loop
    insert into public.parties(party_type,name) values('PERSON',tag||'_'||i) returning id into person;
    insert into public.owners(party_id,ownership_percentage,is_active)
    values (person,case when i=104 then 75 when i=103 then null else 0.0123 end,i<>104);
  end loop;

  perform pg_temp.drawer_jwt(owner_actor);
  set local role authenticated;
  got:=public.owner_active_share();
  if jsonb_typeof(got->'total_percentage') is distinct from 'string'
    or (got->>'total_percentage')::numeric is distinct from before_total+102*0.0123
    or (got->>'missing_count')::bigint is distinct from before_missing+1
    or public.owner_active_share() is distinct from got then
    raise exception 'Owner aggregate must be unpaginated, decimal, ignore inactive rows and support replay';
  end if;
  reset role;
  perform pg_temp.drawer_jwt(accounting_actor);
  set local role authenticated;
  if public.owner_active_share() is distinct from got then
    raise exception 'Accounting actor in the other branch must see the same global owner aggregate';
  end if;
  reset role;
  perform pg_temp.drawer_jwt(denied_actor);
  set local role authenticated;
  begin
    perform public.owner_active_share();
    raise exception 'A party-only actor obtained owner aggregates';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;
  set local role anon;
  begin
    perform public.owner_active_share();
    raise exception 'Anonymous caller obtained owner aggregates';
  exception when insufficient_privilege then null;
  end;
  reset role;
end $active_share$;

-- Run this final block after the guarded rollback statement.
do $disabled$
begin
  if has_function_privilege('authenticated','public.owner_active_share()','EXECUTE')
     or has_function_privilege('anon','public.owner_active_share()','EXECUTE')
     or has_function_privilege('service_role','public.owner_active_share()','EXECUTE') then
    raise exception 'Rollback must disable client execution of the retained function';
  end if;
end $disabled$;
