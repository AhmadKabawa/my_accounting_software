do $preflight$
begin
  if to_regprocedure('erp.is_policy_setting_key(text)') is null then
    raise exception 'FX-59 preflight: policy-key helper is missing';
  end if;
  if not exists(select 1 from pg_policies where schemaname='public' and tablename='settings' and policyname='p_read')
     or not exists(select 1 from pg_policies where schemaname='public' and tablename='settings' and policyname='p_update')
     or not exists(select 1 from pg_policies where schemaname='public' and tablename='settings' and policyname='p_delete') then
    raise exception 'FX-59 preflight: settings policies are missing';
  end if;
  if exists(
    select 1 from pg_policy p
    where p.polrelid='public.settings'::regclass
      and p.polname in ('p_read','p_update','p_delete')
      and position('not (' in lower(coalesce(pg_get_expr(p.polqual,p.polrelid),'')))>0
  ) then
    raise exception 'FX-59 preflight: policy rows already excluded';
  end if;
end
$preflight$;

drop policy p_read on public.settings;
drop policy p_update on public.settings;
drop policy p_delete on public.settings;

create policy p_read on public.settings
for select to authenticated
using (
  not (scope_type='USER' and erp.is_policy_setting_key(setting_key))
  and (
    scope_type='GLOBAL'
    or (scope_type='BRANCH' and erp.can_access_branch(branch_id))
    or (scope_type='USER' and user_id=(select auth.uid()))
    or erp.has_permission('settings.manage')
  )
);

create policy p_update on public.settings
for update to authenticated
using (
  not (scope_type='USER' and erp.is_policy_setting_key(setting_key))
  and (
    erp.has_permission('settings.manage')
    or (scope_type='USER' and user_id=(select auth.uid())
      and not erp.is_policy_setting_key(setting_key))
  )
)
with check (
  not (scope_type='USER' and erp.is_policy_setting_key(setting_key))
  and (
    erp.has_permission('settings.manage')
    or (scope_type='USER' and user_id=(select auth.uid())
      and not erp.is_policy_setting_key(setting_key))
  )
);

create policy p_delete on public.settings
for delete to authenticated
using (
  not (scope_type='USER' and erp.is_policy_setting_key(setting_key))
  and (
    erp.has_permission('settings.manage')
    or (scope_type='USER' and user_id=(select auth.uid())
      and not erp.is_policy_setting_key(setting_key))
  )
);

notify pgrst,'reload schema';