-- Execute inside a rollback-only test transaction with the candidate installed.
do $fixture$
declare
  tag text := 'pay' || left(replace(gen_random_uuid()::text,'-',''),16);
  scoped_branch bigint;
  outside_branch bigint;
  inactive_party bigint;
  missing_party bigint;
  active_party bigint;
  actor uuid;
  actor_party bigint;
  employee_id bigint;
  role_id bigint;
  idx int;
  draft_id bigint;
  actors jsonb := '[]';
  drafts jsonb := '[]';
begin
  select min(id),max(id) into scoped_branch,outside_branch from public.branches;
  if scoped_branch is null or outside_branch=scoped_branch then
    raise exception 'Two test branches required';
  end if;
  insert into public.parties(party_type,name) values('PERSON',tag||'inactive') returning id into inactive_party;
  insert into public.parties(party_type,name) values('PERSON',tag||'missing') returning id into missing_party;
  insert into public.parties(party_type,name) values('PERSON',tag||'active') returning id into active_party;
  insert into public.owners(party_id,is_active) values(inactive_party,false),(active_party,true);
  for idx in 1..4 loop
    insert into public.payments(branch_id,party_id,payment_type,payment_date,status)
    values(case when idx=4 then outside_branch else scoped_branch end,
      case idx when 1 then inactive_party when 2 then missing_party else active_party end,
      case when idx=1 then 'OWNER_WITHDRAWAL' else 'OWNER_CONTRIBUTION' end,
      now(),'DRAFT') returning id into draft_id;
    drafts := drafts || jsonb_build_array(draft_id);
  end loop;
  for idx in 1..2 loop
    actor := gen_random_uuid();
    insert into public.roles(code,name) values(tag||idx,tag||idx) returning id into role_id;
    insert into public.role_permissions(role_id,permission_id)
      select role_id,id from public.permissions
      where code='finance.payments' or (idx=1 and code='owner.transactions');
    insert into auth.users(id,email,aud,role) values(actor,tag||idx||'@example.invalid','authenticated','authenticated');
    insert into public.parties(party_type,name) values('PERSON',tag||idx) returning id into actor_party;
    insert into public.employees(party_id,branch_id,employee_code)
      values(actor_party,scoped_branch,tag||idx) returning id into employee_id;
    insert into public.users(id,employee_id,username,email) values(actor,employee_id,tag||idx,tag||idx||'@example.invalid');
    insert into public.user_roles(user_id,role_id) values(actor,role_id);
    insert into public.user_branch_access(user_id,branch_id,can_view,can_operate)
      values(actor,scoped_branch,true,true);
    actors := actors || jsonb_build_array(actor);
  end loop;
  perform set_config('closeout.pay_actors',actors::text,true);
  perform set_config('closeout.pay_drafts',drafts::text,true);
end $fixture$;

set local role authenticated;
do $checks$
declare
  actors jsonb := current_setting('closeout.pay_actors')::jsonb;
  drafts jsonb := current_setting('closeout.pay_drafts')::jsonb;
  idx int;
  actor text;
  detail_text text;
begin
  actor := actors->>1;
  perform set_config('request.jwt.claim.sub',actor,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  begin
    perform public.post_payment((drafts->>0)::bigint);
    raise exception 'Expected denial without owner grant';
  exception when sqlstate 'ERP16' then null;
  end;

  actor := actors->>0;
  perform set_config('request.jwt.claim.sub',actor,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  for idx in 0..1 loop
    begin
      perform public.post_payment((drafts->>idx)::bigint);
      raise exception 'Expected inactive or missing owner rejection';
    exception when sqlstate 'ERP22' then
      get stacked diagnostics detail_text = pg_exception_detail;
      if detail_text is distinct from 'OWNER_INACTIVE' then raise; end if;
    end;
  end loop;
  begin
    -- Active owner passes the new predicate, reaches existing GL reason guard.
    perform public.post_payment((drafts->>2)::bigint);
    raise exception 'Expected rejection of missing GL reason';
  exception when sqlstate 'ERP17' then null;
  end;
  begin
    perform public.post_payment((drafts->>3)::bigint);
    raise exception 'Expected denial across branch scope';
  exception when sqlstate 'ERP16' then null;
  end;
end $checks$;
reset role;
do $no_effect$
begin
  if exists (
    select 1 from public.payments where id in (
      select value::bigint from jsonb_array_elements_text(current_setting('closeout.pay_drafts')::jsonb)
    ) and status <> 'DRAFT'
  ) then raise exception 'Rejected posting changed a draft status'; end if;
end $no_effect$;
