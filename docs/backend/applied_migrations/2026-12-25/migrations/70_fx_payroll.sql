create table erp.employee_salary_terms (
  employee_id bigint primary key references public.employees,
  amount numeric not null check(amount>0),
  currency_id bigint not null references public.currencies,
  due_day smallint not null check(due_day between 1 and 31),
  updated_by uuid not null references public.users,
  updated_at timestamptz not null default now()
);
create table erp.salary_accruals (
  id bigint generated always as identity primary key,
  employee_id bigint not null references public.employees,
  party_id bigint not null references public.parties,
  branch_id bigint not null references public.branches,
  salary_month date not null check(extract(day from salary_month)=1),
  due_on date not null,
  amount numeric not null check(amount>0),
  currency_id bigint not null references public.currencies,
  book_quote numeric not null check(book_quote>0),
  payable_gl_id bigint not null references public.gl_accounts,
  created_by uuid not null references public.users,
  unique(employee_id,salary_month)
);
create table erp.payroll_movements (
  id bigint generated always as identity primary key,
  employee_id bigint not null references public.employees,
  branch_id bigint not null references public.branches,
  accrual_id bigint references erp.salary_accruals,
  payment_id bigint unique references public.payments,
  advance_id bigint references erp.payroll_movements,
  kind text not null check(kind in ('PAY','ADVANCE','APPLY')),
  paid_on date not null,
  source_currency_id bigint not null references public.currencies,
  amount numeric not null check(amount>0),
  source_base numeric not null check(source_base>0),
  settlement_rate numeric not null check(settlement_rate>0),
  settled numeric,
  carrying_base numeric,
  request_id uuid not null,
  request_data jsonb not null,
  created_by uuid not null references public.users,
  unique(employee_id,request_id),
  check((kind='ADVANCE' and payment_id is not null and accrual_id is null and advance_id is null
      and settled is null and carrying_base is null)
    or (kind='PAY' and payment_id is not null and accrual_id is not null and advance_id is null
      and settled>0 and carrying_base>0)
    or (kind='APPLY' and payment_id is null and accrual_id is not null and advance_id is not null
      and settled>0 and carrying_base>0))
);
create index fx_payroll_movement_accrual on erp.payroll_movements(accrual_id);
create index fx_payroll_movement_advance on erp.payroll_movements(advance_id);
alter table erp.employee_salary_terms enable row level security;
alter table erp.salary_accruals enable row level security;
alter table erp.payroll_movements enable row level security;
revoke all on erp.employee_salary_terms,erp.salary_accruals,erp.payroll_movements from public,anon,authenticated;

insert into public.payment_reasons(code,name,applies_to,payment_type,gl_account_id)
values('EMP_SAL_ACCRUED','تسديد راتب مستحق','PAYMENT','EMPLOYEE_PAYMENT',erp.gl('SALARIES_PAYABLE'));

create function erp.salary_due_remaining(p_accrual bigint)
returns table(amount numeric,base numeric)
language sql stable security definer set search_path to ''
as $$
  select a.amount-coalesce(sum(m.settled),0),
    round(a.amount/a.book_quote,4)-coalesce(sum(m.carrying_base),0)
  from erp.salary_accruals a
  left join erp.payroll_movements m on m.accrual_id=a.id and
    (m.kind='APPLY' or exists(select 1 from public.payments p where p.id=m.payment_id and p.status='POSTED'))
  where a.id=p_accrual group by a.id;
$$;

create function erp.salary_advance_remaining(p_advance bigint)
returns table(amount numeric,base numeric)
language sql stable security definer set search_path to ''
as $$
  select a.amount-coalesce(sum(m.amount),0),a.source_base-coalesce(sum(m.source_base),0)
  from erp.payroll_movements a
  join public.payments p on p.id=a.payment_id and p.status='POSTED'
  left join erp.payroll_movements m on m.advance_id=a.id
  where a.id=p_advance and a.kind='ADVANCE' group by a.id;
$$;

create function erp.payroll_liability_lines(
  p_accrual bigint,p_settled numeric,p_carry numeric,p_source_base numeric
)
returns jsonb language plpgsql stable security definer set search_path to ''
as $$
declare
  a erp.salary_accruals;
  v_lines jsonb;
  v_difference numeric:=p_carry-p_source_base;
begin
  select * into strict a from erp.salary_accruals where id=p_accrual;
  v_lines:='[]'::jsonb||erp.jl_line(a.payable_gl_id,a.party_id,a.currency_id,1/a.book_quote,
    p_settled,false,p_carry,'تسديد راتب مستحق');
  if v_difference<>0 then
    v_lines:=v_lines||erp.jl_line(erp.gl(case when v_difference>0 then 'FX_GAIN' else 'FX_LOSS' end,a.branch_id),
      null,erp.base_currency_id(),1,abs(v_difference),v_difference>0,abs(v_difference),'فرق صرف راتب محقق');
  end if;
  return v_lines;
end
$$;

create function erp.payroll_payment_offset(
  p_payment bigint,p_gl bigint,p_party bigint,p_currency bigint,p_rate numeric,
  p_amount numeric,p_credit boolean,p_base numeric,p_description text
)
returns jsonb language plpgsql stable security definer set search_path to ''
as $$
declare
  m erp.payroll_movements;
begin
  select * into m from erp.payroll_movements where payment_id=p_payment and kind='PAY';
  if not found then
    return erp.jl_line(p_gl,p_party,p_currency,p_rate,p_amount,p_credit,p_base,p_description);
  end if;
  if p_credit or m.amount is distinct from p_amount or m.source_base is distinct from p_base
    or m.source_currency_id is distinct from p_currency then
    perform erp.raise_err('ERP22','INVALID_STATE','The payroll cash line does not match the authorised settlement');
  end if;
  return erp.payroll_liability_lines(m.accrual_id,m.settled,m.carrying_base,p_base);
end
$$;

create function erp.payroll_payment_guard()
returns trigger language plpgsql security definer set search_path to ''
as $$
declare
  v_reason text;
  m erp.payroll_movements;
begin
  if new.payment_type<>'EMPLOYEE_PAYMENT' then return new; end if;
  if tg_op='UPDATE' and new.status='REVERSED' and old.status='POSTED' then
    select * into m from erp.payroll_movements where payment_id=old.id;
    if found then
      perform pg_advisory_xact_lock(hashtextextended('payroll:'||m.employee_id,0));
      if m.kind='ADVANCE' and exists(select 1 from erp.payroll_movements where advance_id=m.id) then
        perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','The salary advance is already applied to an accrual');
      end if;
    end if;
  end if;
  if new.status<>'POSTED' or new.reversal_of_payment_id is not null then return new; end if;
  select code into v_reason from public.payment_reasons where id=new.reason_id;
  if (v_reason='EMP_SAL_ACCRUED' and not exists(
      select 1 from erp.payroll_movements where payment_id=new.id and kind='PAY'
    )) or (v_reason='EMP_SAL' and exists(
      select 1 from public.employees e join erp.employee_salary_terms t on t.employee_id=e.id
      where e.party_id=new.party_id and e.branch_id=new.branch_id
    )) then
    perform erp.raise_err('ERP22','INVALID_STATE','Use the payroll accrual settlement action for this employee');
  end if;
  return new;
end
$$;
create trigger fx_payroll_payment_guard before insert or update of status on public.payments
for each row execute function erp.payroll_payment_guard();

create function public.save_employee_salary(
  p_branch bigint,p_employee bigint,p_currency bigint,p_amount numeric,p_due_day integer
)
returns bigint language plpgsql security definer set search_path to ''
as $$
begin
  perform erp.require_perm(array['finance.manage','accounting.manage']);
  perform erp.require_branch(p_branch);
  perform pg_advisory_xact_lock(hashtextextended('payroll:'||p_employee,0));
  if not exists(select 1 from public.employees where id=p_employee and branch_id=p_branch and is_active)
    or not exists(select 1 from public.currencies where id=p_currency and is_active)
    or p_amount is null or p_amount<=0 or p_amount>=1e16
    or p_amount<>erp.round_currency(p_amount,p_currency)
    or p_due_day is null or p_due_day not between 1 and 31 then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid salary terms or employee');
  end if;
  insert into erp.employee_salary_terms(employee_id,amount,currency_id,due_day,updated_by)
  values(p_employee,p_amount,p_currency,p_due_day,auth.uid())
  on conflict(employee_id) do update set amount=excluded.amount,currency_id=excluded.currency_id,
    due_day=excluded.due_day,updated_by=excluded.updated_by,updated_at=now();
  return p_employee;
end
$$;

create function public.post_salary_accrual(p_branch bigint,p_employee bigint,p_month date)
returns bigint language plpgsql security definer set search_path to ''
as $$
declare
  v_employee public.employees;
  v_terms erp.employee_salary_terms;
  v_month date:=date_trunc('month',p_month)::date;
  v_due date;
  v_quote numeric;
  v_base numeric;
  v_expense bigint;
  v_payable bigint:=erp.gl('SALARIES_PAYABLE',p_branch);
  v_id bigint;
begin
  perform erp.require_perm(array['finance.manage','accounting.manage']);
  perform erp.require_perm(array['accounting.post']);
  perform erp.require_branch(p_branch);
  perform pg_advisory_xact_lock(hashtextextended('payroll:'||p_employee,0));
  select id into v_id from erp.salary_accruals
  where employee_id=p_employee and salary_month=v_month and branch_id=p_branch;
  if found then return v_id; end if;
  select * into v_employee from public.employees where id=p_employee and branch_id=p_branch and is_active;
  select * into v_terms from erp.employee_salary_terms where employee_id=p_employee;
  if v_month is null or v_employee.id is null or v_terms.employee_id is null
    or not exists(select 1 from public.currencies where id=v_terms.currency_id and is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE','Select a salary month and set terms for an active employee');
  end if;
  v_due:=least(v_month+(v_terms.due_day-1),(v_month+interval '1 month')::date-1);
  if v_due>erp.local_date() then
    perform erp.raise_err('ERP22','INVALID_STATE','The salary due date is in the future');
  end if;
  v_quote:=(erp.fx_quote(v_terms.currency_id,'BOOK',least(statement_timestamp(),
    ((v_due+1)::timestamp at time zone coalesce(nullif(erp.get_setting('TIMEZONE',p_branch,auth.uid()),''),'UTC'))
    -interval '1 microsecond'),p_branch)->>'quote')::numeric;
  v_base:=round(v_terms.amount/v_quote,4);
  select r.gl_account_id into v_expense from public.payment_reasons r join public.gl_accounts g on g.id=r.gl_account_id
  where r.code='EMP_SAL' and r.is_active and g.account_type='EXPENSE' and g.is_active and g.is_postable;
  if v_expense is null or v_base<=0 then
    perform erp.raise_err('ERP22','INVALID_STATE','Salary expense GL or book amount is invalid');
  end if;
  insert into erp.salary_accruals(employee_id,party_id,branch_id,salary_month,due_on,amount,currency_id,
    book_quote,payable_gl_id,created_by)
  values(p_employee,v_employee.party_id,p_branch,v_month,v_due,v_terms.amount,v_terms.currency_id,
    v_quote,v_payable,auth.uid()) returning id into v_id;
  perform erp.sys_begin();
  perform erp.post_journal(v_due,p_branch,'استحقاق راتب / Salary accrual','SALARY_ACCRUAL',v_id,
    '[]'::jsonb||erp.jl_line(v_expense,null,v_terms.currency_id,1/v_quote,v_terms.amount,false,v_base,'مصروف راتب')||
    erp.jl_line(v_payable,v_employee.party_id,v_terms.currency_id,1/v_quote,v_terms.amount,true,v_base,'رواتب مستحقة'));
  return v_id;
end
$$;

create function public.post_payroll_movement(
  p_branch bigint,p_employee bigint,p_kind text,p_date date,p_amount numeric,p_request uuid,
  p_accrual bigint default null,p_account bigint default null,p_advance bigint default null
)
returns bigint language plpgsql security definer set search_path to ''
as $$
declare
  e public.employees;
  a erp.salary_accruals;
  c public.financial_accounts;
  m erp.payroll_movements;
  v_request jsonb:=jsonb_build_array(p_branch,p_kind,p_date,p_amount,p_accrual,p_account,p_advance);
  v_at timestamptz;
  v_currency bigint;
  v_rate numeric:=1;
  v_book_rate numeric;
  v_source_base numeric;
  v_settled numeric;
  v_carry numeric;
  v_due record;
  v_adv record;
  v_payment bigint;
  v_party bigint;
  v_reason bigint;
  v_id bigint;
begin
  perform erp.require_perm(array['finance.manage','accounting.manage']);
  perform erp.require_perm(array['finance.payments']);
  perform erp.require_branch(p_branch);
  perform pg_advisory_xact_lock(hashtextextended('payroll:'||p_employee,0));
  if p_kind is null or p_kind not in ('PAY','ADVANCE','APPLY') or p_request is null
    or p_date is null or p_date>erp.local_date() or p_amount is null or p_amount<=0 or p_amount>=1e16 then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid salary movement');
  end if;
  select * into m from erp.payroll_movements where employee_id=p_employee and request_id=p_request;
  if found then
    if m.request_data is distinct from v_request then
      perform erp.raise_err('ERP22','INVALID_STATE','A payroll movement with different details uses this request key');
    end if;
    return m.id;
  end if;
  if p_kind='ADVANCE' then
    select * into e from public.employees where id=p_employee and branch_id=p_branch and is_active;
    if not found or p_accrual is not null or p_advance is not null then
      perform erp.raise_err('ERP22','INVALID_STATE','Select an active employee in this branch for the advance');
    end if;
    v_party:=e.party_id;
  else
    select * into a from erp.salary_accruals where id=p_accrual and employee_id=p_employee and branch_id=p_branch;
    if not found or p_date<a.due_on then
      perform erp.raise_err('ERP22','INVALID_STATE','The salary accrual is missing or is dated after the movement');
    end if;
    v_party:=a.party_id;
    select * into strict v_due from erp.salary_due_remaining(a.id);
  end if;

  v_at:=least(statement_timestamp(),((p_date+1)::timestamp at time zone
    coalesce(nullif(erp.get_setting('TIMEZONE',p_branch,auth.uid()),''),'UTC'))-interval '1 microsecond');
  if p_kind='APPLY' then
    select * into m from erp.payroll_movements where id=p_advance and kind='ADVANCE'
      and branch_id=p_branch and employee_id=p_employee;
    select * into v_adv from erp.salary_advance_remaining(m.id);
    if not found or p_account is not null or p_date<m.paid_on or p_amount>v_adv.amount then
      perform erp.raise_err('ERP22','INVALID_STATE','Select an available advance and do not exceed its remaining balance');
    end if;
    v_currency:=m.source_currency_id;
    v_book_rate:=m.source_base/m.amount;
    v_source_base:=case when v_adv.amount=p_amount then v_adv.base else round(p_amount*v_book_rate,4) end;
  else
    select * into c from public.financial_accounts where id=p_account and branch_id=p_branch
      and is_active and gl_account_id is not null;
    if not found or p_advance is not null then
      perform erp.raise_err('ERP22','INVALID_STATE','Select an active account in this branch');
    end if;
    v_currency:=c.currency_id;
    v_book_rate:=erp.resolve_rate(v_currency,null,v_at);
    v_source_base:=round(p_amount*v_book_rate,4);
  end if;

  if p_amount<>erp.round_currency(p_amount,v_currency) or v_source_base<=0 then
    perform erp.raise_err('ERP22','INVALID_STATE','Payroll source amount is below ledger precision or fails currency rounding');
  end if;
  if p_kind<>'ADVANCE' then
    v_rate:=(erp.fx_operational_conversion(v_currency,a.currency_id,v_at,p_branch,'SALARY')->>'rate')::numeric;
    v_settled:=erp.round_currency(p_amount*v_rate,a.currency_id);
    if v_settled<=0 or v_settled>v_due.amount then
      perform erp.raise_err('ERP22','INVALID_STATE','Salary settlement cannot exceed the remaining accrual');
    end if;
    v_carry:=case when v_settled=v_due.amount then v_due.base else round(v_settled/a.book_quote,4) end;
    if v_carry<=0 or v_carry>v_due.base or (v_settled<v_due.amount and v_carry=v_due.base) then
      perform erp.raise_err('ERP22','INVALID_STATE','Salary settlement cannot be represented at ledger precision');
    end if;
  end if;
  if p_kind='APPLY' then
    if v_source_base>v_adv.base or (p_amount<v_adv.amount and v_source_base=v_adv.base) then
      perform erp.raise_err('ERP22','INVALID_STATE','Advance application cannot be represented at ledger precision');
    end if;
  end if;

  perform erp.sys_begin();
  if p_kind<>'APPLY' then
    select id into v_reason from public.payment_reasons
    where code=case when p_kind='PAY' then 'EMP_SAL_ACCRUED' else 'EMP_ADV' end
      and is_active and payment_type='EMPLOYEE_PAYMENT'
      and (p_kind='PAY' or gl_account_id=erp.gl('EMPLOYEE_ADVANCES',p_branch));
    if v_reason is null then perform erp.raise_err('ERP17','REASON_MISMATCH','Payroll payment reason is unavailable'); end if;
    insert into public.payments(branch_id,party_id,payment_type,reason_id,payment_date,payment_context)
    values(p_branch,v_party,'EMPLOYEE_PAYMENT',v_reason,v_at,
      case when p_kind='ADVANCE' then 'ADVANCE_PAYMENT' else 'REGULAR_PAYMENT' end) returning id into v_payment;
    insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,direction,line_type)
    values(v_payment,p_account,v_currency,p_amount,'OUT','PAYMENT');
  end if;
  insert into erp.payroll_movements(employee_id,branch_id,accrual_id,payment_id,advance_id,kind,paid_on,
    source_currency_id,amount,source_base,settlement_rate,settled,carrying_base,request_id,request_data,created_by)
  values(p_employee,p_branch,p_accrual,v_payment,p_advance,p_kind,p_date,
    v_currency,p_amount,v_source_base,v_rate,v_settled,v_carry,p_request,v_request,auth.uid())
  returning id into v_id;

  if p_kind='APPLY' then
    perform erp.post_journal(p_date,p_branch,'تطبيق سلفة راتب / Salary advance application',
      'SALARY_ADVANCE_APPLICATION',v_id,
      erp.payroll_liability_lines(a.id,v_settled,v_carry,v_source_base)||
      erp.jl_line(erp.gl('EMPLOYEE_ADVANCES',p_branch),v_party,v_currency,v_book_rate,
        p_amount,true,v_source_base,'تطبيق سلفة موظف'));
  else
    perform public.post_payment(v_payment);
  end if;
  return v_id;
end
$$;

create function public.get_payroll(p_branch bigint,p_month date)
returns jsonb language plpgsql stable security definer set search_path to ''
as $$
declare
  v_month date:=date_trunc('month',coalesce(p_month,erp.local_date()))::date;
begin
  perform erp.require_perm(array['finance.manage','accounting.manage']);
  if not exists(select 1 from public.branches where id=p_branch)
    or not erp.can_access_branch(p_branch,false) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Branch is not accessible');
  end if;
  return jsonb_build_object(
    'month',v_month,'business_date',erp.local_date(),
    'employees',coalesce((select jsonb_agg(jsonb_build_object('id',e.id,'name',p.name,
      'active',e.is_active and e.branch_id=p_branch,'amount',case when e.branch_id=p_branch then t.amount::text end,
      'currency_id',case when e.branch_id=p_branch then t.currency_id end,
      'due_day',case when e.branch_id=p_branch then t.due_day end,
      'accrual',case when a.id is not null then jsonb_build_object('id',a.id,'amount',a.amount::text,
        'currency_id',a.currency_id,'due_on',a.due_on,'remaining',r.amount::text) end
    ) order by p.name,e.id)
      from public.employees e join public.parties p on p.id=e.party_id
      left join erp.employee_salary_terms t on t.employee_id=e.id
      left join erp.salary_accruals a on a.employee_id=e.id and a.branch_id=p_branch and a.salary_month=v_month
      left join lateral erp.salary_due_remaining(a.id) r on true
      where (e.branch_id=p_branch and e.is_active) or a.id is not null),'[]'::jsonb),
    'advances',coalesce((select jsonb_agg(jsonb_build_object('id',m.id,'employee_id',m.employee_id,
      'currency_id',m.source_currency_id,'remaining',r.amount::text,'date',m.paid_on) order by m.paid_on,m.id)
      from erp.payroll_movements m join lateral erp.salary_advance_remaining(m.id) r on r.amount>0
      where m.branch_id=p_branch and m.kind='ADVANCE'),'[]'::jsonb),
    'accounts',coalesce((select jsonb_agg(jsonb_build_object('id',id,'name',name,'currency_id',currency_id) order by name,id)
      from public.financial_accounts where branch_id=p_branch and is_active and gl_account_id is not null),'[]'::jsonb),
    'currencies',coalesce((select jsonb_agg(jsonb_build_object('id',id,'code',code,'active',is_active,
      'decimal_places',decimal_places,'rounding_method',rounding_method) order by code,id)
      from public.currencies),'[]'::jsonb));
end
$$;

do $$
declare
  p record;
  v_body text;
begin
  for p in select * from (values
    ('erp.fx_operational_conversion(bigint,bigint,timestamptz,bigint,text)',
      $old$    when 'PAYMENT' then$old$,
      $new$    when 'SALARY' then
      v_from_side:=erp.fx_side('EXPENSE_SALARY');
      v_to_side:=v_from_side;
    when 'PAYMENT' then$new$),
    ('erp.fx_snapshot_payment_line()',
      $old$  v_operation:=case
    when v_payment.payment_type='CUSTOMER_RECEIPT'$old$,
      $new$  v_operation:=case
    when v_payment.payment_type='EMPLOYEE_PAYMENT' then 'EXPENSE_SALARY'
    when v_payment.payment_type='CUSTOMER_RECEIPT'$new$),
    ('erp.post_payment_core(bigint)',
      $old$v_lines:=v_lines||erp.jl_line(rs.gl_account_id,pay.party_id,ln.currency_id,v_rate,
        ln.amount,ln.direction='IN',v_amt_base,rs.name);$old$,
      $new$v_lines:=v_lines||erp.payroll_payment_offset(pay.id,rs.gl_account_id,pay.party_id,ln.currency_id,v_rate,
        ln.amount,ln.direction='IN',v_amt_base,rs.name);$new$)
  ) as patches(signature,before_text,after_text)
  loop
    v_body:=replace(pg_get_functiondef(p.signature::regprocedure),E'\r\n',E'\n');
    if (length(v_body)-length(replace(v_body,p.before_text,'')))/length(p.before_text)<>1 then
      raise exception 'Unexpected payroll dependency definition: %',p.signature;
    end if;
    execute replace(v_body,p.before_text,p.after_text);
  end loop;
end
$$;

revoke all on function erp.salary_due_remaining(bigint),erp.salary_advance_remaining(bigint),
  erp.payroll_liability_lines(bigint,numeric,numeric,numeric),
  erp.payroll_payment_offset(bigint,bigint,bigint,bigint,numeric,numeric,boolean,numeric,text),
  erp.payroll_payment_guard() from public,anon,authenticated;
revoke all on function public.save_employee_salary(bigint,bigint,bigint,numeric,integer),
  public.post_salary_accrual(bigint,bigint,date),
  public.post_payroll_movement(bigint,bigint,text,date,numeric,uuid,bigint,bigint,bigint),
  public.get_payroll(bigint,date) from public,anon;
grant execute on function public.save_employee_salary(bigint,bigint,bigint,numeric,integer),
  public.post_salary_accrual(bigint,bigint,date),
  public.post_payroll_movement(bigint,bigint,text,date,numeric,uuid,bigint,bigint,bigint),
  public.get_payroll(bigint,date) to authenticated;
notify pgrst,'reload schema';
