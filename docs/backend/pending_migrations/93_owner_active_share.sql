-- Proposed: run only after backend review; no live deployment in this PR.
begin;
create or replace function public.owner_active_share()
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
revoke all on function public.owner_active_share() from public, anon;
grant execute on function public.owner_active_share() to authenticated;
commit;
