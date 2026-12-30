-- Run only in a rollback-only test transaction.
begin;
set local lock_timeout = '4s';
set local statement_timeout = '35s';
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

do $owner_search$
declare
  v_branch bigint;
  own_only_role bigint;
  party_only_role bigint;
  both_role bigint;
  own_only uuid;
  party_only uuid;
  both_actor uuid;
  first_party bigint;
  second_party bigint;
  tag text:='ownersearch_'||left(replace(gen_random_uuid()::text,'-',''),12);
  fixture_phone text:='09'||lpad(floor(random()*100000000)::bigint::text,8,'0');
begin
  select min(id) into v_branch from public.branches;
  if v_branch is null then raise exception 'Test branch required'; end if;
  insert into public.roles(code,name) values(tag||'_own',tag) returning id into own_only_role;
  insert into public.roles(code,name) values(tag||'_party',tag) returning id into party_only_role;
  insert into public.roles(code,name) values(tag||'_both',tag) returning id into both_role;
  insert into public.role_permissions(role_id,permission_id)
  select own_only_role,id from public.permissions where code='owner.transactions'
  union all select party_only_role,id from public.permissions where code='parties.view'
  union all select both_role,id from public.permissions where code in ('owner.transactions','parties.view');
  own_only:=pg_temp.drawer_actor(own_only_role,v_branch,null);
  party_only:=pg_temp.drawer_actor(party_only_role,v_branch,null);
  both_actor:=pg_temp.drawer_actor(both_role,v_branch,null);

  insert into public.parties(party_type,name) values('PERSON',tag||'_Beta') returning id into second_party;
  insert into public.parties(party_type,name,phone)
    values('PERSON',tag||'_Alpha',fixture_phone) returning id into first_party;
  insert into public.owners(party_id,is_active) values(first_party,true),(second_party,true);

  perform pg_temp.drawer_jwt(own_only);
  set local role authenticated;
  if (select count(*) from public.owners o left join public.parties p on p.id=o.party_id
      where o.party_id in (first_party,second_party) and p.id is null)<>2
     or exists(select 1 from public.owners o join public.parties p on p.id=o.party_id
      where o.party_id=first_party and (p.name ilike tag||'%' or p.phone=fixture_phone)) then
    raise exception 'Owner-only access must retain owners while hiding linked party identity';
  end if;
  reset role;
  perform pg_temp.drawer_jwt(party_only);
  set local role authenticated;
  if not exists(select 1 from public.parties where id=first_party)
     or exists(select 1 from public.owners where party_id in (first_party,second_party)) then
    raise exception 'Party-only access must not grant access to the owner relation';
  end if;
  reset role;
  perform pg_temp.drawer_jwt(both_actor);
  set local role authenticated;
  if (select o.party_id from public.owners o join public.parties p on p.id=o.party_id
      where o.party_id in (first_party,second_party) and p.name ilike tag||'%'
      order by p.name asc nulls last,o.id asc limit 1) is distinct from first_party
     or (select o.party_id from public.owners o join public.parties p on p.id=o.party_id
      where o.party_id in (first_party,second_party) and p.phone=fixture_phone) is distinct from first_party then
    raise exception 'Both permissions must preserve name ordering and phone search';
  end if;
  reset role;
end $owner_search$;
select 'OWNER_SEARCH_RLS_BOUNDARY_PASS' as outcome;
rollback;
