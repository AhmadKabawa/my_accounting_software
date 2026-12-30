-- Test project only. SQL role tests use simulated JWT claims.
-- Run inside a rollback-only transaction after applying the candidate body.
do $fixture$
declare
  tag text := 'own' || left(replace(gen_random_uuid()::text,'-',''),16);
  branch_id bigint;
  idx int;
  actor uuid;
  principal_role bigint;
  employee_id bigint;
  actor_party bigint;
  owner_party bigint;
  target_party bigint;
  identities jsonb := '[]';
begin
  select min(id) into branch_id from public.branches;
  if branch_id is null then raise exception 'Test branch required'; end if;
  insert into public.parties(party_type,name) values('PERSON',tag||'target') returning id into target_party;
  for idx in 1..3 loop
    actor := gen_random_uuid();
    insert into public.roles(code,name) values(tag||idx,tag||idx) returning id into principal_role;
    insert into public.role_permissions(role_id,permission_id)
      select principal_role,id from public.permissions
      where code='parties.view' or (idx in(1,2) and code='owner.transactions')
        or (idx=2 and code='parties.manage');
    insert into auth.users(id,email,aud,role) values(actor,tag||idx||'@example.invalid','authenticated','authenticated');
    insert into public.parties(party_type,name) values('PERSON',tag||idx) returning id into actor_party;
    insert into public.employees(party_id,branch_id,employee_code)
      values(actor_party,branch_id,tag||idx) returning id into employee_id;
    insert into public.users(id,employee_id,username,email) values(actor,employee_id,tag||idx,tag||idx||'@example.invalid');
    insert into public.user_roles(user_id,role_id) values(actor,principal_role);
    insert into public.user_branch_access(user_id,branch_id,can_view,can_operate) values(actor,branch_id,true,true);
    identities := identities || jsonb_build_array(actor);
  end loop;
  perform set_config('closeout.owner_actors',identities::text,true);
  perform set_config('closeout.owner_target',target_party::text,true);
  perform set_config('closeout.owner_tag',tag,true);
end $fixture$;

set local role authenticated;
do $acceptance$
declare
  actors jsonb := current_setting('closeout.owner_actors')::jsonb;
  target bigint := current_setting('closeout.owner_target')::bigint;
  tag text := current_setting('closeout.owner_tag');
  actor text;
  result jsonb;
  saved_id bigint;
  revision text;
  detail_text text;
begin
  actor := actors->>2;
  perform set_config('request.jwt.claim.sub',actor,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  begin
    perform public.save_party_role(target,null,'OWNER',null,'{}',null);
    raise exception 'Expected denial without owner permission';
  exception when sqlstate 'ERP16' then null;
  end;

  actor := actors->>0;
  perform set_config('request.jwt.claim.sub',actor,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  begin
    perform public.save_party_role(null,jsonb_build_object('party_type','PERSON','name',tag||'denied'),'OWNER',null,'{}',null);
    raise exception 'Expected denial without party-write permission';
  exception when sqlstate 'ERP16' then null;
  end;

  result := public.save_party_role(target,null,'OWNER',null,'{}',null);
  saved_id := (result->>'role_id')::bigint;
  revision := result->>'role_updated_at';
  if result->>'role' <> 'OWNER' or revision is null or not exists (
    select 1 from public.owners where id=saved_id and party_id=target and ownership_percentage is null
  ) then raise exception 'Existing-party owner creation did not preserve null share'; end if;
  begin
    perform public.save_party_role(target,null,'OWNER',null,'{}',null);
    raise exception 'Expected duplicate owner rejection on replay';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics detail_text = pg_exception_detail;
    if detail_text is distinct from 'role_exists;role_id=' || saved_id then raise; end if;
  end;
  begin
    perform public.save_party_role(target,null,'OWNER',saved_id,'{"expected_updated_at":"2000-01-01T00:00:00Z"}',null);
    raise exception 'Expected stale owner revision rejection';
  exception when sqlstate 'ERP33' then null;
  end;
  perform public.save_party_role(target,null,'OWNER',saved_id,
    jsonb_build_object('expected_updated_at',revision,'ownership_percentage',12.3456),null);
  if (select ownership_percentage from public.owners where id=saved_id) is distinct from 12.3456::numeric
     or (select count(*) from public.owners where party_id=target) <> 1 then
    raise exception 'Owner update or replay invariants failed';
  end if;

  actor := actors->>1;
  perform set_config('request.jwt.claim.sub',actor,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  begin
    perform public.save_party_role(null,jsonb_build_object('party_type','PERSON','name',tag||'invalid'),
      'OWNER',null,'{"ownership_percentage":101}',null);
    raise exception 'Expected out-of-range owner share rejection';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics detail_text = pg_exception_detail;
    if detail_text is distinct from 'field=ownership_percentage' then raise; end if;
  end;
  if exists(select 1 from public.parties where name=tag||'invalid') then
    raise exception 'Invalid owner role left a party behind';
  end if;
  result := public.save_party_role(null,jsonb_build_object('party_type','PERSON','name',tag||'new'),
    'OWNER',null,'{"ownership_percentage":100}',null);
  if not exists (
    select 1 from public.owners o join public.parties p on o.party_id=p.id
    where o.id=(result->>'role_id')::bigint and p.name=tag||'new' and o.ownership_percentage=100
  ) then raise exception 'Party and owner were not created together'; end if;
end $acceptance$;
reset role;
