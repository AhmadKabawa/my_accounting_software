begin;
set local lock_timeout = '4s';
set local statement_timeout = '35s';
do $baseline$
begin
  if to_regprocedure('public.owner_active_share()') is not null then
    raise exception '122 owner share signature already exists';
  end if;
  if not exists (
    select 1
    from pg_catalog.pg_class c cross join pg_catalog.pg_policies p
    where c.oid='public.owners'::regclass and c.relrowsecurity
      and p.schemaname='public' and p.tablename='owners'
      and p.policyname='p_read' and p.cmd='SELECT' and p.roles=array['authenticated']::name[]
      and p.qual=$permission$( SELECT erp.has_any_permission('{owner.transactions,accounting.view}'::text[]) AS has_any_permission)$permission$
  ) then raise exception '122 owners read policy changed'; end if;
end $baseline$;

create function public.owner_active_share()
returns jsonb
language plpgsql stable security invoker set search_path = ''
as $$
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
$$;

revoke execute on function public.owner_active_share() from public;
revoke execute on function public.owner_active_share() from anon;
revoke execute on function public.owner_active_share() from service_role;
grant execute on function public.owner_active_share() to authenticated;
commit;
