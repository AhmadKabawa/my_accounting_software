begin;
set local role authenticated;
do $test$
declare u uuid := gen_random_uuid();
begin
  perform set_config('request.jwt.claim.sub',u::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);
  begin
    insert into public.settings(scope_type,user_id,setting_key,value_text)
    values ('USER',u,'FX_MAX_DEVIATION_PERCENT','99');
    raise exception 'RLS allowed a USER policy override';
  exception when insufficient_privilege then
    if sqlerrm not like '%row-level security%' then raise; end if;
  end;
end
$test$;
rollback;
