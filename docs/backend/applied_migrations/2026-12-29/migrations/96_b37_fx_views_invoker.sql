-- B-37 phase 2. Exchange rate underlying table grants all columns and p_read=true.
-- SECURITY INVOKER retains identical authorized data, removes owner bypass.
do $guard$ begin
 if not exists(select 1 from pg_class where oid='public.v_exchange_rate_history'::regclass and md5(pg_get_viewdef(oid,true))='5626c97fca0690d8992cb72f918790ef' and reloptions is null) then raise exception 'B37 FX view baseline changed: v_exchange_rate_history'; end if;
 if not exists(select 1 from pg_class where oid='public.v_latest_approved_exchange_rates'::regclass and md5(pg_get_viewdef(oid,true))='b6a05fb572525556cd13b77cd43add49' and reloptions is null) then raise exception 'B37 FX view baseline changed: v_latest_approved_exchange_rates'; end if;
end $guard$;
alter view public.v_exchange_rate_history set (security_invoker=true);
alter view public.v_latest_approved_exchange_rates set (security_invoker=true);
notify pgrst,'reload schema';
