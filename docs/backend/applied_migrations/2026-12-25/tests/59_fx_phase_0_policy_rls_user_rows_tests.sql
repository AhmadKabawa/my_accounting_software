begin;
do $setup$
declare
  u uuid;
begin
  select usr.id into u
  from public.users usr
  join public.user_roles ur on ur.user_id=usr.id
  join public.role_permissions rp on rp.role_id=ur.role_id
  join public.permissions p on p.id=rp.permission_id
  where p.code='settings.manage'
  order by usr.created_at
  limit 1;
  if u is null then
    raise exception 'FX-59 test fixture missing: an authenticated settings.manage user is required';
  end if;
  perform set_config('request.jwt.claim.sub',u::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);
  insert into public.settings(scope_type,user_id,setting_key,value_text)
  values ('USER',u,'FX_RLS_TEST_EXISTING','original');
end
$setup$;
set local role authenticated;
do $test$
declare
  u uuid;
  visible_rows integer;
  affected_rows integer;
begin
  u:=auth.uid();
  if u is null then
    raise exception 'FX-59 test fixture failed: JWT subject was not applied';
  end if;
  if not erp.has_permission('settings.manage') then
    raise exception 'FX-59 test fixture failed: settings.manage is required';
  end if;
  select count(*) into visible_rows
  from public.settings
  where scope_type='USER'
    and user_id=u
    and erp.is_policy_setting_key(setting_key);
  if visible_rows<>0 then
    raise exception 'RLS exposed USER-scoped policy settings to a manager';
  end if;
  update public.settings set value_text='tampered'
  where scope_type='USER' and user_id=u and setting_key='FX_RLS_TEST_EXISTING';
  get diagnostics affected_rows = row_count;
  if affected_rows<>0 then
    raise exception 'RLS allowed a manager to update a USER-scoped policy setting';
  end if;
  delete from public.settings
  where scope_type='USER' and user_id=u and setting_key='FX_RLS_TEST_EXISTING';
  get diagnostics affected_rows = row_count;
  if affected_rows<>0 then
    raise exception 'RLS allowed a manager to delete a USER-scoped policy setting';
  end if;
  begin
    insert into public.settings(scope_type,user_id,setting_key,value_text)
    values ('USER',u,'FX_RLS_TEST_INSERT','99');
    raise exception 'RLS allowed a manager to insert a USER-scoped policy setting';
  exception when insufficient_privilege then
    if sqlerrm not like '%row-level security%' then raise; end if;
  end;
end
$test$;
rollback;
