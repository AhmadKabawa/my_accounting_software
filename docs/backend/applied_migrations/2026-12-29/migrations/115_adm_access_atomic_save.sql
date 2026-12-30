create or replace function public.admin_save_user_access(p_user_id uuid, p_expected jsonb, p_is_active boolean default null, p_role_ids bigint[] default null, p_branches jsonb default null)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare v_active boolean; v_current jsonb; v_revoked boolean := false;
begin
  if not erp.has_permission('users.manage') then perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك صلاحية إدارة المستخدمين','users.manage'); end if;
  -- one lock for all access writes: two admins cannot remove each other concurrently
  perform pg_advisory_xact_lock(hashtext('erp.admin_access'));
  if p_user_id = auth.uid() then perform erp.raise_err('ERP16','PERMISSION_DENIED','لا يمكنك تعديل صلاحيات وصولك بنفسك'); end if;
  select u.is_active into v_active from public.users u where u.id = p_user_id for update;
  if not found then perform erp.raise_err('P0002','NOT_FOUND','المستخدم غير موجود'); end if;
  if not erp.is_super_admin() and exists (select 1 from public.user_roles ur join public.roles r on r.id = ur.role_id where ur.user_id = p_user_id and r.code = 'SUPER_ADMIN') then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','حساب مدير النظام يديره مدير النظام فقط'); end if;
  v_current := jsonb_build_object('is_active', v_active,
    'role_ids', coalesce((select jsonb_agg(role_id order by role_id) from public.user_roles where user_id = p_user_id), '[]'::jsonb),
    'branches', coalesce((select jsonb_agg(jsonb_build_object('branch_id', branch_id,'can_view', can_view, 'can_operate', can_operate) order by branch_id) from public.user_branch_access where user_id = p_user_id), '[]'::jsonb));
  if p_expected is distinct from v_current then raise exception 'تغيّرت بيانات المستخدم، أعد التحميل' using errcode = '40001'; end if;
  if p_role_ids is not null then
    if cardinality(p_role_ids) = 0 or exists (select 1 from unnest(p_role_ids) x(id) where not exists (select 1 from public.roles r where r.id = x.id and (r.is_active or exists (select 1 from public.user_roles ur where ur.user_id = p_user_id and ur.role_id = r.id)))) then
      perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأدوار فارغة أو تحوي دوراً غير صالح'); end if;
    insert into public.user_roles (user_id, role_id, assigned_by) select p_user_id, x.id, auth.uid() from (select distinct unnest(p_role_ids) id) x
     where not exists (select 1 from public.user_roles ur where ur.user_id = p_user_id and ur.role_id = x.id);
    delete from public.user_roles where user_id = p_user_id and role_id <> all (p_role_ids);
  end if;
  if p_branches is not null then
    if jsonb_typeof(p_branches) <> 'array' then perform erp.raise_err('ERP22','INVALID_STATE','صيغة الفروع غير صالحة'); end if;
    if exists (select 1 from jsonb_to_recordset(p_branches) as b(branch_id bigint, can_view boolean, can_operate boolean) where b.branch_id is null or b.can_view is not true or b.can_operate is null)
       or (select count(*) <> count(distinct b.branch_id) from jsonb_to_recordset(p_branches) as b(branch_id bigint))
       or exists (select 1 from jsonb_to_recordset(p_branches) as b(branch_id bigint) where not exists (select 1 from public.branches br where br.id = b.branch_id and (br.is_active or exists (select 1 from public.user_branch_access a where a.user_id = p_user_id and a.branch_id = br.id)))) then
      perform erp.raise_err('ERP22','INVALID_STATE','فرع مكرر أو غير صالح'); end if;
    delete from public.user_branch_access a where a.user_id = p_user_id and not exists (select 1 from jsonb_to_recordset(p_branches) as b(branch_id bigint) where b.branch_id = a.branch_id);
    update public.user_branch_access a set can_view = b.can_view, can_operate = b.can_operate from jsonb_to_recordset(p_branches) as b(branch_id bigint, can_view boolean, can_operate boolean)
     where a.user_id = p_user_id and a.branch_id = b.branch_id and (a.can_view, a.can_operate) is distinct from (b.can_view, b.can_operate);
    insert into public.user_branch_access (user_id, branch_id, can_view, can_operate) select p_user_id, b.branch_id, b.can_view, b.can_operate from jsonb_to_recordset(p_branches) as b(branch_id bigint, can_view boolean, can_operate boolean)
     where not exists (select 1 from public.user_branch_access a where a.user_id = p_user_id and a.branch_id = b.branch_id);
  end if;
  if (p_role_ids is not null or p_branches is not null) and not exists (select 1 from public.user_branch_access where user_id = p_user_id)
     and not exists (select 1 from public.user_roles ur join public.roles r on r.id = ur.role_id where ur.user_id = p_user_id and r.code = 'SUPER_ADMIN') then
    perform erp.raise_err('ERP22','INVALID_STATE','يجب تحديد فرع واحد على الأقل'); end if;
  if p_is_active is not null and p_is_active <> v_active then
    update public.users set is_active = p_is_active where id = p_user_id;
    if not p_is_active then delete from auth.sessions where user_id = p_user_id; v_revoked := true; end if;
  end if;
  return jsonb_build_object('user_id', p_user_id, 'sessions_revoked', v_revoked);
end $$;

create or replace function public.admin_save_role_policy(p_role_id bigint, p_expected jsonb, p_code text, p_name text, p_description text, p_is_active boolean, p_permission_ids bigint[])
returns jsonb language plpgsql security definer set search_path to '' as $$
declare v_role public.roles%rowtype; v_id bigint := p_role_id; v_current jsonb; v_perms bigint[] := coalesce(p_permission_ids, '{}');
begin
  if not erp.is_super_admin() then perform erp.raise_err('ERP16','PERMISSION_DENIED','تعديل الأدوار لمدير النظام فقط'); end if;
  perform pg_advisory_xact_lock(hashtext('erp.admin_access'));
  if coalesce(trim(p_name), '') = '' or p_is_active is null or exists (select 1 from unnest(v_perms) x(id) where not exists (select 1 from public.permissions p where p.id = x.id)) then
    perform erp.raise_err('ERP22','INVALID_STATE','بيانات الدور غير صالحة'); end if;
  if v_id is null then
    if coalesce(p_code, '') !~ '^[A-Za-z][A-Za-z0-9_]{1,29}$' then perform erp.raise_err('ERP22','INVALID_STATE','رمز الدور غير صالح'); end if;
    insert into public.roles (code, name, description, is_active, is_system_role) values (p_code, trim(p_name), p_description, p_is_active, false) returning id into v_id;
  else
    select * into v_role from public.roles where id = v_id for update;
    if not found then perform erp.raise_err('P0002','NOT_FOUND','الدور غير موجود'); end if;
    if v_role.code = 'SUPER_ADMIN' or exists (select 1 from public.user_roles where user_id = auth.uid() and role_id = v_id) then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','لا يمكن تعديل دور مدير النظام أو دورك الحالي'); end if;
    v_current := jsonb_build_object('name', v_role.name, 'description', v_role.description, 'is_active', v_role.is_active,
      'permission_ids', coalesce((select jsonb_agg(permission_id order by permission_id) from public.role_permissions where role_id = v_id), '[]'::jsonb));
    if p_expected is distinct from v_current then raise exception 'تغيّر الدور، أعد التحميل' using errcode = '40001'; end if;
    if p_code is distinct from v_role.code then perform erp.raise_err('ERP22','INVALID_STATE','رمز الدور لا يتغير'); end if;
    update public.roles set name = trim(p_name), description = p_description, is_active = p_is_active where id = v_id;
  end if;
  delete from public.role_permissions where role_id = v_id and permission_id <> all (v_perms);
  insert into public.role_permissions (role_id, permission_id) select v_id, x.id from (select distinct unnest(v_perms) id) x
   where not exists (select 1 from public.role_permissions rp where rp.role_id = v_id and rp.permission_id = x.id);
  return jsonb_build_object('role_id', v_id);
end $$;

-- Called by the reset-password Edge Function with the caller's JWT. Idempotent.
create or replace function public.admin_prepare_password_reset(p_user_id uuid)
returns void language plpgsql security definer set search_path to '' as $$
begin
  if not erp.has_permission('users.manage') then perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك صلاحية إدارة المستخدمين','users.manage'); end if;
  if p_user_id = auth.uid() then perform erp.raise_err('ERP22','INVALID_STATE','غيّر كلمة مرورك من ملفك الشخصي'); end if;
  if not exists (select 1 from public.users where id = p_user_id) then perform erp.raise_err('P0002','NOT_FOUND','المستخدم غير موجود'); end if;
  if not erp.is_super_admin() and exists (select 1 from public.user_roles ur join public.roles r on r.id = ur.role_id left join public.role_permissions rp on rp.role_id = r.id left join public.permissions p on p.id = rp.permission_id
       where ur.user_id = p_user_id and (r.code = 'SUPER_ADMIN' or (p.code is not null and not erp.has_permission(p.code)))) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','لا يمكنك إعادة تعيين كلمة مرور هذا الحساب'); end if;
  update public.users set must_change_password = true, failed_login_attempts = 0, locked_until = null where id = p_user_id;
  delete from auth.sessions where user_id = p_user_id;
end $$;

create or replace function public.admin_find_orphan_auth(p_email text)
returns uuid language sql stable security definer set search_path to '' as $$
  select a.id from auth.users a where lower(a.email) = lower(p_email) and a.created_at < now() - interval '5 minutes' and not exists (select 1 from public.users u where u.id = a.id)
$$;

revoke all on function public.admin_save_user_access(uuid,jsonb,boolean,bigint[],jsonb), public.admin_save_role_policy(bigint,jsonb,text,text,text,boolean,bigint[]), public.admin_prepare_password_reset(uuid), public.admin_find_orphan_auth(text) from public, anon, authenticated;
grant execute on function public.admin_save_user_access(uuid,jsonb,boolean,bigint[],jsonb), public.admin_save_role_policy(bigint,jsonb,text,text,text,boolean,bigint[]), public.admin_prepare_password_reset(uuid) to authenticated;
grant execute on function public.admin_find_orphan_auth(text) to service_role;
notify pgrst, 'reload schema';