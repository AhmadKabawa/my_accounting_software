do $$
begin
  if exists(select 1 from erp.employee_salary_terms)
    or exists(select 1 from erp.salary_accruals) or exists(select 1 from erp.payroll_movements) then
    raise exception 'Payroll terms or financial history exist';
  end if;
end
$$;
do $$
declare
  p record;
  v_body text;
begin
  for p in select * from (values
    ('erp.fx_operational_conversion(bigint,bigint,timestamptz,bigint,text)',
      $old$    when 'SALARY' then
      v_from_side:=erp.fx_side('EXPENSE_SALARY');
      v_to_side:=v_from_side;
    when 'PAYMENT' then$old$,
      $new$    when 'PAYMENT' then$new$),
    ('erp.fx_snapshot_payment_line()',
      $old$  v_operation:=case
    when v_payment.payment_type='EMPLOYEE_PAYMENT' then 'EXPENSE_SALARY'
    when v_payment.payment_type='CUSTOMER_RECEIPT'$old$,
      $new$  v_operation:=case
    when v_payment.payment_type='CUSTOMER_RECEIPT'$new$),
    ('erp.post_payment_core(bigint)',
      $old$v_lines:=v_lines||erp.payroll_payment_offset(pay.id,rs.gl_account_id,pay.party_id,ln.currency_id,v_rate,
        ln.amount,ln.direction='IN',v_amt_base,rs.name);$old$,
      $new$v_lines:=v_lines||erp.jl_line(rs.gl_account_id,pay.party_id,ln.currency_id,v_rate,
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

drop trigger fx_payroll_payment_guard on public.payments;
drop function public.get_payroll(bigint,date);
drop function public.post_payroll_movement(bigint,bigint,text,date,numeric,uuid,bigint,bigint,bigint);
drop function public.post_salary_accrual(bigint,bigint,date);
drop function public.save_employee_salary(bigint,bigint,bigint,numeric,integer);
drop function erp.payroll_payment_guard();
drop function erp.payroll_payment_offset(bigint,bigint,bigint,bigint,numeric,numeric,boolean,numeric,text);
drop function erp.payroll_liability_lines(bigint,numeric,numeric,numeric);
drop function erp.salary_advance_remaining(bigint);
drop function erp.salary_due_remaining(bigint);
drop table erp.payroll_movements,erp.salary_accruals,erp.employee_salary_terms;
delete from public.payment_reasons where code='EMP_SAL_ACCRUED';
notify pgrst,'reload schema';
