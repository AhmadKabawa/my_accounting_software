begin;
do $setup$
declare
  u uuid;
begin
  select id into u from public.users order by created_at limit 1;
  if u is null then
    raise exception 'FX-59 test fixture missing: create an authenticated test user first';
  end if;
  perform set_config('request.jwt.claim.sub',u::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);
end
$setup$;
set local role authenticated;
do $test$
declare
  u uuid;
  visible_rows integer;
begin
  u:=auth.uid();
  if u is null then
    raise exception 'FX-59 test fixture failed: JWT subject was not applied';
  end if;
  select count(*) into visible_rows
  from public.settings
  where scope_type='USER'
    and user_id=u
    and erp.is_policy_setting_key(setting_key);
  if visible_rows<>0 then
    raise exception 'RLS exposed USER-scoped policy settings';
  end if;
  begin
    insert into public.settings(scope_type,user_id,setting_key,value_text)
    values ('USER',u,'FX_RLS_TEST_USER_OVERRIDE','99');
    raise exception 'RLS allowed a USER policy override';
  exception when insufficient_privilege then
    if sqlerrm not like '%row-level security%' then raise; end if;
  end;
end
$test$;
rollback;
