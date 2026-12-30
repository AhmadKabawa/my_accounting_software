create table erp.employee_create_requests(
  caller_id uuid not null,
  request_id uuid not null,
  payload jsonb not null,
  employee_id bigint not null references public.employees(id) on delete cascade,
  party_id bigint not null,
  created_at timestamptz not null default now(),
  primary key (caller_id, request_id)
);
alter table erp.employee_create_requests enable row level security;
revoke all on erp.employee_create_requests from public, anon, authenticated;
create index ix_employee_create_requests_employee on erp.employee_create_requests(employee_id);

create function public.create_employee_atomic(
  p_request uuid, p_branch bigint, p_party_id bigint, p_name text, p_phone text,
  p_employee_code text, p_job_title text, p_hire_date date, p_active boolean
) returns jsonb language plpgsql security definer set search_path to ''
as $$
declare
  v_uid uuid := auth.uid();
  v_name text := nullif(btrim(p_name), '');
  v_phone text := nullif(btrim(p_phone), '');
  v_code text := nullif(btrim(p_employee_code), '');
  v_job text := nullif(btrim(p_job_title), '');
  v_payload jsonb;
  v_prev erp.employee_create_requests;
  v_party public.parties;
  v_party_id bigint := p_party_id;
  v_employee bigint;
begin
  if v_uid is null or not erp.has_permission('hr.view') or not erp.has_permission('hr.manage')
     or not erp.has_permission('parties.view')
     or (p_party_id is null and not erp.has_permission('parties.manage')) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك صلاحية إنشاء موظف');
  end if;
  if p_branch is null or not erp.can_access_branch(p_branch, true)
     or not exists(select 1 from public.branches where id = p_branch and is_active) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك صلاحية العمل على هذا الفرع','EMPLOYEE_BRANCH');
  end if;
  if p_request is null or (p_party_id is null and v_name is null)
     or (p_party_id is not null and (v_name is not null or v_phone is not null)) then
    perform erp.raise_err('ERP22','INVALID_STATE','بيانات طلب إنشاء الموظف غير صالحة','EMPLOYEE_INVALID');
  end if;

  v_payload := jsonb_build_object('branch',p_branch,'party',p_party_id,'name',v_name,'phone',v_phone,
    'code',v_code,'job',v_job,'hire',p_hire_date,'active',coalesce(p_active,true));
  perform pg_advisory_xact_lock(hashtextextended('employee-create:'||v_uid::text||':'||p_request::text, 0));
  select * into v_prev from erp.employee_create_requests where caller_id = v_uid and request_id = p_request;
  if found then
    if v_prev.payload is distinct from v_payload then
      perform erp.raise_err('ERP22','INVALID_STATE','تغيّر طلب الإنشاء','EMPLOYEE_REQUEST_CONFLICT');
    end if;
    return jsonb_build_object('employee_id',v_prev.employee_id,'party_id',v_prev.party_id,'replayed',true);
  end if;

  if p_party_id is null then
    insert into public.parties(party_type, name, phone, is_active)
      values('PERSON', v_name, v_phone, true) returning id into v_party_id;
  else
    select * into v_party from public.parties where id = p_party_id for update;
    if v_party.id is null or v_party.party_type <> 'PERSON' or not v_party.is_active
       or exists(select 1 from public.employees where party_id = p_party_id) then
      perform erp.raise_err('ERP22','INVALID_STATE','الشخص المحدد غير مؤهل للربط','EMPLOYEE_PARTY_INELIGIBLE');
    end if;
  end if;

  insert into public.employees(party_id, employee_code, job_title, branch_id, hire_date, is_active)
    values(v_party_id, v_code, v_job, p_branch, p_hire_date, coalesce(p_active,true))
    returning id into v_employee;
  insert into erp.employee_create_requests(caller_id, request_id, payload, employee_id, party_id)
    values(v_uid, p_request, v_payload, v_employee, v_party_id);
  return jsonb_build_object('employee_id',v_employee,'party_id',v_party_id,'replayed',false);
exception when unique_violation then
  perform erp.raise_err('ERP22','INVALID_STATE','رمز الموظف أو الشخص مستخدم مسبقاً','EMPLOYEE_DUPLICATE');
  return null;
end $$;

revoke all on function public.create_employee_atomic(uuid,bigint,bigint,text,text,text,text,date,boolean) from public, anon;
grant execute on function public.create_employee_atomic(uuid,bigint,bigint,text,text,text,text,date,boolean) to authenticated;
notify pgrst, 'reload schema';
