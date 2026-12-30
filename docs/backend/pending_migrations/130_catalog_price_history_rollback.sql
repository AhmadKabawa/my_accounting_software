-- Disable the new endpoint only. Preserve the price table, audit evidence and policies.
begin;
set local lock_timeout = '4s';
set local search_path = pg_catalog, public;

do $retirement$
begin
  if to_regprocedure('public.list_variant_price_history(bigint,bigint,bigint,bigint,integer)') is null then
    raise exception '130 retirement requires the installed endpoint';
  end if;
  if md5(pg_get_functiondef('public.list_variant_price_history(bigint,bigint,bigint,bigint,integer)'::regprocedure)) <> '991a004ed2d8a74ee03aa93e9d9c2af0'
     or not has_function_privilege('authenticated','public.list_variant_price_history(bigint,bigint,bigint,bigint,integer)','EXECUTE') then
    raise exception '130 retirement requires the exact enabled endpoint';
  end if;
end $retirement$;

revoke execute on function public.list_variant_price_history(bigint,bigint,bigint,bigint,integer) from authenticated;

do $verify$
begin
  if exists (
    select 1 from unnest(array['anon','authenticated','service_role']) as roles(role_name)
    where has_function_privilege(role_name,'public.list_variant_price_history(bigint,bigint,bigint,bigint,integer)','EXECUTE')
  ) or not has_table_privilege('authenticated','public.audit_logs','SELECT')
     or not has_column_privilege('authenticated','public.users','username','SELECT') then
    raise exception '130 retirement changed unexpected access';
  end if;
end $verify$;

notify pgrst, 'reload schema';
commit;
