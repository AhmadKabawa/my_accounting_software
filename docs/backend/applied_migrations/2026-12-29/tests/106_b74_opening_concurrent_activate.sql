-- Execute in session B while A holds its write lock.
begin;
set local lock_timeout='800ms';
do $check$ declare admin uuid; facts jsonb; begin
 select u.id into strict admin from public.users u join public.user_roles ur on ur.user_id=u.id
 join public.roles r on r.id=ur.role_id where u.is_active and r.is_active and r.code='SUPER_ADMIN' order by u.id limit 1;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',admin,'role','authenticated')::text,true);
 set local role authenticated;
 facts:=public.opening_readiness(1);
 assert facts ? 'is_ready';
 begin
   perform public.set_opening_cost_policy(1,true);
   raise exception 'Activation did not wait for the inventory writer';
 exception when lock_not_available then null;
 end;
 assert erp.get_setting('REQUIRE_COST_ON_SALE',1)='N';
 reset role;
end $check$;
select 'concurrent writer blocked activation before write' result;
rollback;