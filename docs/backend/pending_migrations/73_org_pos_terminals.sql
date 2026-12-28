begin;
set local lock_timeout='5s';

-- Serialize opening against administration on the terminal row, including when
-- there is no session row yet. Keep the published RPC and its existing checks.
do $$
declare definition text:=pg_get_functiondef('public.pos_open_shift(uuid,bigint,jsonb)'::regprocedure);
  old_line text:='select * into t from public.pos_terminals where id=p_terminal and is_active;';
begin
  if length(definition)-length(replace(definition,old_line,''))<>length(old_line) then
    raise exception 'Unexpected pos_open_shift definition';
  end if;
  execute replace(definition,old_line,
    'select * into t from public.pos_terminals where id=p_terminal and is_active for update;');
end $$;

create function erp.org_pos_require_branch(p_branch bigint) returns void
language plpgsql stable security definer set search_path to ''
as $$
begin
  if auth.uid() is null or p_branch is null or not erp.has_permission('pos.manage')
     or not erp.can_access_branch(p_branch,true)
     or not exists(select 1 from public.branches b where b.id=p_branch and b.is_active) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك صلاحية إدارة نقاط هذا الفرع');
  end if;
end $$;

create function erp.org_pos_user_eligible(p_user uuid,p_branch bigint) returns boolean
language sql stable security definer set search_path to ''
as $$
  select exists (
    select 1 from public.users u
    join public.employees e on e.id=u.employee_id and e.is_active
    join public.user_roles ur on ur.user_id=u.id
    join public.roles r on r.id=ur.role_id and r.is_active
    where u.id=p_user and u.is_active and (
      r.code='SUPER_ADMIN' or (
        exists (select 1 from public.role_permissions rp join public.permissions p
          on p.id=rp.permission_id where rp.role_id=r.id and p.code='pos.session')
        and exists (select 1 from public.user_branch_access a
          where a.user_id=u.id and a.branch_id=p_branch and a.can_operate)
      )
    )
  )
$$;

create function erp.org_pos_terminal_visible(p_terminal bigint,p_operate boolean)
returns boolean language sql stable security definer set search_path to ''
as $$
  select exists(select 1 from public.pos_terminals t
    where t.id=p_terminal and erp.can_access_branch(t.branch_id,p_operate))
$$;

-- Preserve the existing users.manage administration path and personal reads.
-- The restrictive policies scope the separate pos.manage path.
create policy org_pos_assignment_read on public.user_pos_terminals
  as restrictive for select to authenticated using (
    user_id=auth.uid() or erp.has_permission('users.manage')
    or erp.org_pos_terminal_visible(pos_terminal_id,false)
  );
create policy org_pos_assignment_insert on public.user_pos_terminals
  as restrictive for insert to authenticated with check (
    erp.has_permission('users.manage') or erp.org_pos_terminal_visible(pos_terminal_id,true)
  );
create policy org_pos_assignment_update on public.user_pos_terminals
  as restrictive for update to authenticated using (
    erp.has_permission('users.manage') or erp.org_pos_terminal_visible(pos_terminal_id,true)
  ) with check (
    erp.has_permission('users.manage') or erp.org_pos_terminal_visible(pos_terminal_id,true)
  );
create policy org_pos_assignment_delete on public.user_pos_terminals
  as restrictive for delete to authenticated using (
    erp.has_permission('users.manage') or erp.org_pos_terminal_visible(pos_terminal_id,true)
  );

create function erp.org_pos_terminal_guard() returns trigger
language plpgsql security definer set search_path to ''
as $$
declare changed_configuration boolean;
begin
  if tg_op='DELETE' then
    if exists(select 1 from public.pos_sessions s where s.pos_terminal_id=old.id and s.status='OPEN') then
      perform erp.raise_err('ERP22','INVALID_STATE','أغلق الورديات المفتوحة أولاً','ORG_POS_OPEN_SHIFT');
    end if;
    return old;
  end if;

  new.name:=btrim(new.name);
  new.code:=btrim(new.code);
  if new.name='' or new.code='' then
    perform erp.raise_err('ERP22','INVALID_STATE','الاسم والرمز مطلوبان');
  end if;
  if tg_op='UPDATE' and new.branch_id<>old.branch_id then
    perform erp.raise_err('ERP22','INVALID_STATE','فرع نقطة البيع لا يتغير');
  end if;
  changed_configuration:=tg_op='INSERT' or row(new.cashbox_id,new.default_bank_account_id,new.default_warehouse_id)
    is distinct from row(old.cashbox_id,old.default_bank_account_id,old.default_warehouse_id);
  if tg_op='UPDATE' and (changed_configuration or (old.is_active and not new.is_active))
     and exists(select 1 from public.pos_sessions s where s.pos_terminal_id=old.id and s.status='OPEN') then
    perform erp.raise_err('ERP22','INVALID_STATE','أغلق الورديات المفتوحة أولاً','ORG_POS_OPEN_SHIFT');
  end if;
  if changed_configuration or (tg_op='UPDATE' and new.is_active and not old.is_active) then
    if not exists(
      select 1 from public.cashboxes cb join public.cashbox_accounts ca on ca.cashbox_id=cb.id
      join public.currencies c on c.id=ca.currency_id and c.is_active
      join public.financial_accounts f on f.cashbox_account_id=ca.id and f.type='CASH'
        and f.currency_id=ca.currency_id and f.is_active and f.gl_account_id is not null
        and (f.branch_id=cb.branch_id or f.branch_id is null)
      where cb.id=new.cashbox_id and cb.branch_id=new.branch_id and cb.is_active and ca.is_active
    ) then
      perform erp.raise_err('ERP22','INVALID_STATE','اختر صندوقاً صالحاً للفرع','ORG_POS_CASHBOX');
    end if;
    if not exists(select 1 from public.warehouses w where w.id=new.default_warehouse_id
      and w.branch_id=new.branch_id and w.is_active and w.is_sellable) then
      perform erp.raise_err('ERP11','WAREHOUSE_NOT_SELLABLE','اختر مستودعاً قابلاً للبيع في الفرع','ORG_POS_WAREHOUSE');
    end if;
    if new.default_bank_account_id is not null and not exists(
      select 1 from public.bank_accounts b where b.id=new.default_bank_account_id and b.is_active
        and (b.branch_id=new.branch_id or b.branch_id is null)
    ) then
      perform erp.raise_err('ERP22','INVALID_STATE','اختر حساباً بنكياً صالحاً للفرع','ORG_POS_BANK');
    end if;
  end if;
  return new;
end $$;

create trigger trg_org_pos_terminal_guard before insert or update or delete on public.pos_terminals
for each row execute function erp.org_pos_terminal_guard();

create function erp.org_pos_assignment_guard() returns trigger
language plpgsql security definer set search_path to ''
as $$
declare v_terminal public.pos_terminals;
begin
  if tg_op='UPDATE' and row(new.user_id,new.pos_terminal_id) is distinct from row(old.user_id,old.pos_terminal_id) then
    perform erp.raise_err('ERP22','INVALID_STATE','غيّر الإسناد بإلغاء الرابط ثم إنشاء رابط جديد');
  end if;
  select * into v_terminal from public.pos_terminals
    where id=case when tg_op='DELETE' then old.pos_terminal_id else new.pos_terminal_id end for update;
  if tg_op='DELETE' then
    if exists(select 1 from public.pos_sessions s where s.pos_terminal_id=old.pos_terminal_id
      and s.cashier_user_id=old.user_id and s.status='OPEN') then
      perform erp.raise_err('ERP22','INVALID_STATE','أغلق وردية الكاشير أولاً','ORG_POS_OPEN_SHIFT');
    end if;
    return old;
  end if;
  -- Clearing a legacy default is allowed even if the old assignment is ineligible.
  if tg_op='INSERT' or (new.is_default and not old.is_default) then
    if not v_terminal.is_active or not erp.org_pos_user_eligible(new.user_id,v_terminal.branch_id) then
      perform erp.raise_err('ERP22','INVALID_STATE','الحساب أو نقطة البيع غير مؤهل للإسناد','ORG_POS_INELIGIBLE');
    end if;
  end if;
  return new;
end $$;

create trigger trg_org_pos_assignment_guard before insert or update or delete on public.user_pos_terminals
for each row execute function erp.org_pos_assignment_guard();

create function public.org_pos_terminals(
  p_branch bigint,p_search text,p_status text,p_sort text,p_desc boolean,p_limit integer,p_offset integer
) returns jsonb language plpgsql stable security definer set search_path to ''
as $$
begin
  perform erp.org_pos_require_branch(p_branch);
  return (
    with searched as (
      select t.id,t.name,t.code,t.is_active,t.cashbox_id,t.default_bank_account_id,t.default_warehouse_id,
        cb.name as cashbox_name,b.account_name as bank_name,w.name as warehouse_name,
        exists(select 1 from public.pos_sessions s where s.pos_terminal_id=t.id and s.status='OPEN') as has_open_shift
      from public.pos_terminals t left join public.cashboxes cb on cb.id=t.cashbox_id and cb.branch_id=t.branch_id
      left join public.bank_accounts b on b.id=t.default_bank_account_id and (b.branch_id=t.branch_id or b.branch_id is null)
      left join public.warehouses w on w.id=t.default_warehouse_id and w.branch_id=t.branch_id
      where t.branch_id=p_branch and (
        strpos(lower(t.name),lower(btrim(coalesce(p_search,''))))>0
        or strpos(lower(t.code),lower(btrim(coalesce(p_search,''))))>0)
    ), filtered as (
      select * from searched
      where p_status is null or (p_status='active' and is_active) or (p_status='inactive' and not is_active)
    ), ranked as (
      select *,row_number() over(order by
        case when not coalesce(p_desc,false) then case when p_sort='code' then lower(code) else lower(name) end end asc,
        case when p_desc then case when p_sort='code' then lower(code) else lower(name) end end desc,id) as ordinal
      from filtered
    ), page as (
      select * from ranked order by ordinal
      limit greatest(0,least(coalesce(p_limit,25),100)) offset greatest(0,coalesce(p_offset,0))
    )
    select jsonb_build_object(
      'items',coalesce((select jsonb_agg(to_jsonb(page)-'ordinal' order by ordinal) from page),'[]'::jsonb),
      'total',(select count(*) from filtered),
      'counts',(select jsonb_build_object('active',count(*) filter(where is_active),
           'inactive',count(*) filter(where not is_active)) from searched))
  );
end $$;

create function public.org_pos_cashiers(
  p_branch bigint,p_terminal bigint,p_search text,p_status text,p_sort text,p_desc boolean,p_limit integer,p_offset integer
) returns jsonb language plpgsql stable security definer set search_path to ''
as $$
declare terminal_active boolean:=true;
begin
  perform erp.org_pos_require_branch(p_branch);
  if p_terminal is not null then
    select t.is_active into terminal_active from public.pos_terminals t where t.id=p_terminal and t.branch_id=p_branch;
    if not found then perform erp.raise_err('ERP16','PERMISSION_DENIED','نقطة البيع خارج نطاق الفرع'); end if;
  end if;
  return (
    with roster as (
      select e.id as employee_id,pa.name as employee_name,u.id as user_id,u.username,
        coalesce(u.is_active,false) as account_active,
        up.id is not null as assigned,coalesce(up.is_default,false) as is_default,
        terminal_active and erp.org_pos_user_eligible(u.id,p_branch) and
          (u.id<>auth.uid() or erp.is_super_admin()) as can_assign,
        up.id is not null and (u.id<>auth.uid() or erp.is_super_admin()) as can_manage_assignment,
        exists(select 1 from public.pos_sessions s where s.pos_terminal_id=p_terminal
          and s.cashier_user_id=u.id and s.status='OPEN') as has_open_shift
      from public.employees e join public.parties pa on pa.id=e.party_id
      left join public.users u on u.employee_id=e.id
      left join public.user_pos_terminals up on up.user_id=u.id and up.pos_terminal_id=p_terminal
      where up.id is not null or (e.is_active and (e.branch_id=p_branch or
        erp.org_pos_user_eligible(u.id,p_branch)))
    ), searched as (
      select * from roster
      where strpos(lower(employee_name),lower(btrim(coalesce(p_search,''))))>0
        or strpos(lower(coalesce(username,'')),lower(btrim(coalesce(p_search,''))))>0
    ), filtered as (
      select * from searched where p_status is null
        or (p_status='assigned' and assigned)
        or (p_status='unassigned' and not assigned and user_id is not null)
        or (p_status='noAccount' and user_id is null)
        or (p_status='eligible' and can_assign)
    ), ranked as (
      select *,row_number() over(order by
        case when not coalesce(p_desc,false) then
          case when p_sort='username' then lower(username) else lower(employee_name) end end asc nulls last,
        case when p_desc then
          case when p_sort='username' then lower(username) else lower(employee_name) end end desc nulls last,
        employee_id,user_id) as ordinal
      from filtered
    ), page as (
      select * from ranked order by ordinal
      limit greatest(0,least(coalesce(p_limit,25),100)) offset greatest(0,coalesce(p_offset,0))
    )
    select jsonb_build_object(
      'items',coalesce((select jsonb_agg(to_jsonb(page)-'ordinal' order by ordinal) from page),'[]'::jsonb),
      'total',(select count(*) from filtered),
      'counts',(select jsonb_build_object('assigned',count(*) filter(where assigned),
        'unassigned',count(*) filter(where not assigned and user_id is not null),
        'noAccount',count(*) filter(where user_id is null)) from searched))
  );
end $$;

create function public.org_pos_set_assignment(
  p_branch bigint,p_terminal bigint,p_user uuid,p_operation text
) returns boolean language plpgsql security definer set search_path to ''
as $$
declare target public.pos_terminals; previous_default bigint;
begin
  perform erp.org_pos_require_branch(p_branch);
  if p_operation is null or p_operation not in ('assign','remove','default') or p_user is null then
    perform erp.raise_err('ERP22','INVALID_STATE','إجراء إسناد غير صالح');
  end if;
  if p_user=auth.uid() and not erp.is_super_admin() then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','لا يمكنك تعديل صلاحيات وصولك بنفسك','ORG_POS_SELF');
  end if;
  perform pg_advisory_xact_lock(hashtextextended('org-pos-user:'||p_user::text,0));
  if p_operation='default' then
    select pos_terminal_id into previous_default from public.user_pos_terminals
    where user_id=p_user and is_default;
    if previous_default is not null and previous_default<>p_terminal
       and not erp.org_pos_terminal_visible(previous_default,true) then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','النقطة الافتراضية الحالية خارج نطاق إدارتك','ORG_POS_DEFAULT_SCOPE');
    end if;
  end if;
  perform id from public.pos_terminals where id in (p_terminal,previous_default) order by id for update;
  select * into target from public.pos_terminals where id=p_terminal and branch_id=p_branch;
  if not found then perform erp.raise_err('ERP16','PERMISSION_DENIED','نقطة البيع خارج نطاق الفرع'); end if;

  if p_operation='remove' then
    delete from public.user_pos_terminals where user_id=p_user and pos_terminal_id=p_terminal;
  elsif p_operation='assign' then
    insert into public.user_pos_terminals(user_id,pos_terminal_id)
    values(p_user,p_terminal) on conflict(user_id,pos_terminal_id) do nothing;
  else
    if not target.is_active or not erp.org_pos_user_eligible(p_user,p_branch)
       or not exists(select 1 from public.user_pos_terminals where user_id=p_user and pos_terminal_id=p_terminal) then
      perform erp.raise_err('ERP22','INVALID_STATE','اختر إسناداً مؤهلاً قبل تعيين الافتراضية','ORG_POS_INELIGIBLE');
    end if;
    update public.user_pos_terminals set is_default=false
      where user_id=p_user and is_default and pos_terminal_id=previous_default
        and pos_terminal_id<>p_terminal;
    update public.user_pos_terminals set is_default=true
      where user_id=p_user and pos_terminal_id=p_terminal and not is_default;
  end if;
  return true;
exception when unique_violation then
  perform erp.raise_err('ERP22','INVALID_STATE','تغيّرت الافتراضية أثناء الحفظ، حدّث القائمة','ORG_POS_DEFAULT_CONFLICT');
  return false;
end $$;

create function public.org_pos_save_terminal(p_branch bigint,p_terminal bigint,p_request uuid,p_name text,
  p_code text,p_cashbox bigint,p_warehouse bigint,p_bank bigint,p_initial_user uuid
) returns bigint language plpgsql security definer set search_path to ''
as $$
declare terminal_id bigint; previous public.pos_terminals;
begin
  perform erp.org_pos_require_branch(p_branch);
  if p_terminal is null then
    if p_request is null then perform erp.raise_err('ERP22','INVALID_STATE','معرف طلب الإنشاء مطلوب'); end if;
    perform pg_advisory_xact_lock(hashtextextended('org-pos-create:'||p_request::text,0));
    select * into previous from public.pos_terminals where uuid=p_request;
    if found then
      if row(previous.branch_id,previous.name::text,previous.code::text,previous.cashbox_id,
             previous.default_warehouse_id,previous.default_bank_account_id)
         is distinct from row(p_branch,btrim(p_name),btrim(p_code),p_cashbox,p_warehouse,p_bank)
         or (p_initial_user is not null and not exists(select 1 from public.user_pos_terminals a
              where a.pos_terminal_id=previous.id and a.user_id=p_initial_user)) then
        perform erp.raise_err('ERP22','INVALID_STATE','تغيّر طلب الإنشاء');
      end if;
      return previous.id;
    end if;
    insert into public.pos_terminals(uuid,branch_id,name,code,cashbox_id,default_warehouse_id,default_bank_account_id)
      values(p_request,p_branch,btrim(p_name),btrim(p_code),p_cashbox,p_warehouse,p_bank) returning id into terminal_id;
    if p_initial_user is not null then
      perform public.org_pos_set_assignment(p_branch,terminal_id,p_initial_user,'assign');
    end if;
  else
    update public.pos_terminals
      set name=btrim(p_name),code=btrim(p_code),cashbox_id=p_cashbox,
          default_warehouse_id=p_warehouse,default_bank_account_id=p_bank
      where id=p_terminal and branch_id=p_branch returning id into terminal_id;
    if terminal_id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','نقطة البيع خارج نطاق الفرع'); end if;
  end if;
  return terminal_id;
exception when unique_violation then
  perform erp.raise_err('ERP22','INVALID_STATE','رمز نقطة البيع مستخدم','ORG_POS_DUPLICATE_CODE');
  return null;
end $$;

create function public.org_pos_set_terminal_status(p_branch bigint,p_terminal bigint,p_active boolean)
returns boolean language plpgsql security definer set search_path to ''
as $$
begin
  perform erp.org_pos_require_branch(p_branch);
  update public.pos_terminals set is_active=p_active where id=p_terminal and branch_id=p_branch;
  if not found then perform erp.raise_err('ERP16','PERMISSION_DENIED','نقطة البيع خارج نطاق الفرع'); end if;
  return true;
end $$;

revoke all on function erp.org_pos_require_branch(bigint),erp.org_pos_user_eligible(uuid,bigint),
  erp.org_pos_terminal_visible(bigint,boolean),erp.org_pos_terminal_guard(),erp.org_pos_assignment_guard()
  from public,anon,authenticated;
grant execute on function erp.org_pos_terminal_visible(bigint,boolean) to authenticated;

revoke all on function public.org_pos_terminals(bigint,text,text,text,boolean,integer,integer),
  public.org_pos_cashiers(bigint,bigint,text,text,text,boolean,integer,integer),
  public.org_pos_save_terminal(bigint,bigint,uuid,text,text,bigint,bigint,bigint,uuid),
  public.org_pos_set_assignment(bigint,bigint,uuid,text),public.org_pos_set_terminal_status(bigint,bigint,boolean)
  from public,anon,authenticated;
grant execute on function public.org_pos_terminals(bigint,text,text,text,boolean,integer,integer),
  public.org_pos_cashiers(bigint,bigint,text,text,text,boolean,integer,integer),
  public.org_pos_save_terminal(bigint,bigint,uuid,text,text,bigint,bigint,bigint,uuid),
  public.org_pos_set_assignment(bigint,bigint,uuid,text),public.org_pos_set_terminal_status(bigint,bigint,boolean)
  to authenticated;

commit;
