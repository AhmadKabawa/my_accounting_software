-- mgtkjmkaydqrugvhplci test only. Run simultaneously in two sessions.
-- Compare backend PIDs, interval overlap and both digests. Sequences advance.
begin;
set local statement_timeout='12s';
do $setup$
declare actor uuid;
begin
  select u.id into strict actor from public.users u join public.user_roles ur on ur.user_id=u.id
    join public.roles r on r.id=ur.role_id
    where r.code='SUPER_ADMIN' and r.is_active and u.is_active order by u.id limit 1;
  perform set_config('request.jwt.claim.sub',actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
end $setup$;
set local role authenticated;
with first_call as materialized (
  select clock_timestamp() started,md5(public.suggest_party_role_code('CUSTOMER')) customer_hash
), hold as materialized (
  select *,pg_sleep(4) from first_call
)
select pg_backend_pid() as session_pid,started,customer_hash,
  md5(public.suggest_party_role_code('SUPPLIER')) supplier_hash,clock_timestamp() finished
from hold;
rollback;
