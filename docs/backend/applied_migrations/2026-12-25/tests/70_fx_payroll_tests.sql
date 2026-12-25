-- Test project mgtkjmkaydqrugvhplci only. Requires migration 70.
begin;
do $$
declare
  v_actor uuid;
  v_branch bigint;
  v_cash bigint;
  v_usd_cash bigint;
  v_usd bigint:=erp.base_currency_id();
  v_syp bigint;
  v_party bigint;
  v_employee bigint;
  v_accrual bigint;
  v_date date;
  v_pay bigint;
  v_advance bigint;
  v_applied bigint;
  v_payment bigint;
  v_jid bigint;
  v_retry uuid:=gen_random_uuid();
  v_final bigint;
  v_data jsonb;
begin
  perform set_config('request.jwt.claim.sub','',true);
  perform set_config('request.jwt.claims','{}',true);
  begin
    perform public.get_payroll(1,null);
    raise exception 'Anonymous payroll read was allowed';
  exception when sqlstate 'ERP16' then null;
  end;

  select id into strict v_syp from public.currencies where code='SYP' and is_active;
  select u.id,a.branch_id,s.id,f.id into v_actor,v_branch,v_cash,v_usd_cash
  from public.users u join auth.users au on au.id=u.id
  join public.user_branch_access a on a.user_id=u.id and a.can_operate
  join public.financial_accounts s on s.branch_id=a.branch_id and s.currency_id=v_syp
  join public.financial_accounts f on f.branch_id=a.branch_id and f.currency_id=v_usd
  where u.is_active and s.is_active and f.is_active and s.gl_account_id is not null and f.gl_account_id is not null
  order by a.branch_id,u.id,s.id,f.id limit 1;
  if v_actor is null then raise exception 'Payroll fixture requires an eligible operator with both currencies'; end if;
  perform set_config('request.jwt.claim.sub',v_actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',v_actor,'role','authenticated')::text,true);
  v_date:=erp.local_date();

  begin
    perform public.get_payroll(-1,v_date);
    raise exception 'Unscoped payroll read was allowed';
  exception when sqlstate 'ERP16' then null;
  end;

  insert into public.parties(party_type,code,name)
  values('PERSON','P-'||replace(gen_random_uuid()::text,'-',''),'FX salary test')
  returning id into v_party;
  insert into public.employees(party_id,branch_id,employee_code)
  values(v_party,v_branch,'E-'||replace(gen_random_uuid()::text,'-',''))
  returning id into v_employee;
  insert into public.exchange_rates(from_currency_id,to_currency_id,rate,buy_quote,
    book_quote,sell_quote,rate_date,is_approved,source,note)
  values(v_usd,v_syp,152,150,152,155,statement_timestamp()-interval '1 microsecond',
    true,'manual','FX payroll fixture');

  perform public.save_employee_salary(v_branch,v_employee,v_usd,30,1);
  v_accrual:=public.post_salary_accrual(v_branch,v_employee,v_date);
  if v_accrual is distinct from public.post_salary_accrual(v_branch,v_employee,v_date) then
    raise exception 'Salary accrual for an employee and month is not unique';
  end if;
  select id into strict v_jid from public.journal_entries
    where source_type='SALARY_ACCRUAL' and source_id=v_accrual and status='POSTED';
  if not exists(select 1 from public.journal_entry_lines where journal_entry_id=v_jid
      and credit_base=30 and gl_account_id=erp.gl('SALARIES_PAYABLE',v_branch))
    or not exists(select 1 from public.journal_entry_lines l join public.payment_reasons r on r.gl_account_id=l.gl_account_id
      where r.code='EMP_SAL' and l.journal_entry_id=v_jid and l.debit_base=30) then
    raise exception 'Salary expense and liability were not posted at book';
  end if;

  v_pay:=public.post_payroll_movement(v_branch,v_employee,'PAY',v_date,1550,v_retry,v_accrual,v_cash);
  if v_pay is distinct from public.post_payroll_movement(v_branch,v_employee,'PAY',v_date,1550,v_retry,v_accrual,v_cash)
    or (select amount from erp.salary_due_remaining(v_accrual)) is distinct from 20::numeric then
    raise exception 'The partial local salary payment did not leave 20 USD, or was duplicated';
  end if;
  select payment_id into strict v_payment from erp.payroll_movements where id=v_pay;
  select id into strict v_jid from public.journal_entries
    where source_type='PAYMENT' and source_id=v_payment and status='POSTED';
  if not exists(select 1 from public.payments where id=v_payment and payment_type='EMPLOYEE_PAYMENT' and status='POSTED')
    or not exists(select 1 from public.payment_lines where payment_id=v_payment and fx_quote=155
      and fx_side=erp.fx_side('EXPENSE_SALARY'))
    or not exists(select 1 from public.journal_entry_lines where journal_entry_id=v_jid
      and gl_account_id=erp.gl('FX_LOSS',v_branch) and round(debit_base,2)=0.20) then
    raise exception 'Actual employee payment omitted the salary quote snapshot or realized loss';
  end if;

  v_advance:=public.post_payroll_movement(v_branch,v_employee,'ADVANCE',v_date,1550,
    gen_random_uuid(),null,v_cash);
  v_applied:=public.post_payroll_movement(v_branch,v_employee,'APPLY',v_date,1550,
    gen_random_uuid(),v_accrual,null,v_advance);
  if (select amount from erp.salary_advance_remaining(v_advance)) is distinct from 0::numeric
    or (select amount from erp.salary_due_remaining(v_accrual)) is distinct from 10::numeric then
    raise exception 'Applying the employee advance did not consume it and reduce salary to 10 USD';
  end if;
  select payment_id into strict v_payment from erp.payroll_movements where id=v_advance;
  begin
    perform public.reverse_payment(v_payment,'Payroll fixture');
    raise exception 'An advance with an application was reversed';
  exception when sqlstate 'ERP02' then null;
  end;
  begin
    perform public.post_payroll_movement(v_branch,v_employee,'PAY',v_date,11,gen_random_uuid(),v_accrual,v_usd_cash);
    raise exception 'Payroll overpayment was accepted';
  exception when sqlstate 'ERP22' then null;
  end;
  v_final:=public.post_payroll_movement(v_branch,v_employee,'PAY',v_date,10,gen_random_uuid(),v_accrual,v_usd_cash);
  v_data:=public.get_payroll(v_branch,v_date);
  if not exists(select 1 from jsonb_array_elements(v_data->'employees') e
      where (e->>'id')::bigint=v_employee and (e#>>'{accrual,remaining}')::numeric=0) then
    raise exception 'Payroll screen contract did not report zero remaining salary';
  end if;
  select payment_id into strict v_payment from erp.payroll_movements where id=v_final;
  perform public.reverse_payment(v_payment,'Payroll fixture reversal');
  if (select amount from erp.salary_due_remaining(v_accrual)) is distinct from 10::numeric then
    raise exception 'Reversing the salary payment did not recover its balance';
  end if;
  if exists(
    select 1 from public.journal_entries j join public.journal_entry_lines l on l.journal_entry_id=j.id
    where (j.source_type='SALARY_ACCRUAL' and j.source_id=v_accrual)
      or (j.source_type='SALARY_ADVANCE_APPLICATION' and j.source_id=v_applied)
      or (j.source_type='PAYMENT' and j.source_id in (
        select payment_id from erp.payroll_movements where id in (v_pay,v_advance,v_final)))
    group by j.id having sum(l.debit_base)<>sum(l.credit_base) or sum(l.debit_base)<=0
  ) then raise exception 'Payroll posted an empty or unbalanced journal'; end if;
end
$$;
rollback;
