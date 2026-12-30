begin;
set local lock_timeout = '4s';
set local statement_timeout = '35s';
do $baseline$
begin
  if not exists (
    select 1 from pg_catalog.pg_proc p
    where p.oid = to_regprocedure('public.owner_active_share()')
      and not p.prosecdef and p.provolatile='s'
      and p.proconfig=array['search_path=""'] and p.prosrc=$definition$
begin
  if not erp.has_any_permission(array['owner.transactions','accounting.view']) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك الصلاحية المطلوبة لهذه العملية','owners');
  end if;
  return (
    select jsonb_build_object(
      'missing_count', count(*) filter (where ownership_percentage is null),
      'total_percentage', coalesce(sum(ownership_percentage), 0)::text
    )
    from public.owners
    where is_active
  );
end
$definition$
      and has_function_privilege('authenticated',p.oid,'EXECUTE')
      and not has_function_privilege('anon',p.oid,'EXECUTE')
      and not has_function_privilege('service_role',p.oid,'EXECUTE')
  ) then raise exception '122 owner share rollback definition or ACL changed'; end if;
end $baseline$;

revoke execute on function public.owner_active_share() from authenticated;
do $disabled$
begin
  if has_function_privilege('authenticated','public.owner_active_share()','EXECUTE')
     or has_function_privilege('anon','public.owner_active_share()','EXECUTE')
     or has_function_privilege('service_role','public.owner_active_share()','EXECUTE') then
    raise exception 'Rollback must disable client execution of the retained function';
  end if;
end $disabled$;

commit;
