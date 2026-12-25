begin;
do $test$
declare
  u uuid;
begin
  select id into u from public.users order by created_at limit 1;
  if u is null then
    raise exception 'FX-58 test fixture missing: create an authenticated test user first';
  end if;
  if md5(pg_get_functiondef('erp.get_setting(text,bigint,uuid)'::regprocedure)) is distinct from 'c8fcfc47e68886cb3591ba3663fdc942' then
    raise exception 'Unexpected definition of erp.get_setting(text,bigint,uuid)';
  end if;
  if md5(pg_get_functiondef('erp.is_policy_setting_key(text)'::regprocedure)) is distinct from 'cb4d4f0d2ab3b649fd55ae016c9f215a' then
    raise exception 'Unexpected definition of erp.is_policy_setting_key(text)';
  end if;
  if md5(pg_get_functiondef('erp.resolve_purchase_rate(bigint,numeric,timestamp with time zone,text,bigint,uuid)'::regprocedure)) is distinct from '2f8b1dde3d62ee08c2e6c03f62ffa68b' then
    raise exception 'Unexpected definition of erp.resolve_purchase_rate(bigint,numeric,timestamp with time zone,text,bigint,uuid)';
  end if;
  if md5(pg_get_functiondef('public.post_money_transfer(bigint)'::regprocedure)) is distinct from '63dbf8d31a6fe395f08b2d80ad745971' then
    raise exception 'Unexpected definition of post_money_transfer(bigint)';
  end if;
  if not erp.is_policy_setting_key('FX_MAX_DEVIATION_PERCENT') then
    raise exception 'Missing policy flag';
  end if;
  insert into public.settings(scope_type,user_id,setting_key,value_text)
  values ('USER',u,'FX_MAX_DEVIATION_PERCENT','99');
  if erp.fx_max_deviation_percent(null,u) is distinct from 2 then
    raise exception 'User override bypassed global deviation cap';
  end if;
end
$test$;
rollback;
