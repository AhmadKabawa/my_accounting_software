-- Operational rollback in an explicit transaction. Keep receipts and deny direct
-- status changes. Restoring PATCH access would reopen the cancellation gap.
set local search_path = pg_catalog, public;
set local lock_timeout = '4s';
do $guard$
begin
  if md5(pg_get_functiondef('public.cancel_money_transfer_draft(uuid,bigint,uuid,timestamptz)'::regprocedure))
        is distinct from '5c3768ce40ffdc9ea2c7c9ed33aca4e3'
    or md5((select row_to_json(p)::text from pg_policies p where p.schemaname='public'
        and p.tablename='money_transfers' and p.policyname='money_transfer_draft_update_only'))
        is distinct from '3fc4fcffa616e3c0a061237e5cf0a0d7' then
    raise exception 'T-B2 cancellation signature or policy drift';
  end if;
end $guard$;
revoke execute on function public.cancel_money_transfer_draft(uuid,bigint,uuid,timestamptz) from authenticated;
do $acl$
begin
  if exists (select 1 from (values ('anon'),('authenticated'),('service_role')) r(role_name)
    where has_function_privilege(r.role_name,'public.cancel_money_transfer_draft(uuid,bigint,uuid,timestamptz)','EXECUTE')) then
    raise exception 'Cancellation RPC still executable by a client';
  end if;
end $acl$;
