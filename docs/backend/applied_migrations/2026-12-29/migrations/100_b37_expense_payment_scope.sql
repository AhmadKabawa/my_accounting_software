-- B-37: expense and payment authorization/operating scope before document reads.
do $baseline$ begin
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.post_payment(bigint)'::regprocedure)='51bd6007ca84bfb3dfd222f6f050389f', 'Unexpected baseline: post_payment(bigint)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.reverse_payment(bigint,text)'::regprocedure)='db511f5bfdeaf7d3ae100ed96d862c1a', 'Unexpected baseline: reverse_payment(bigint,text)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.post_expense(bigint)'::regprocedure)='6c63a71c76d4912532045892df0f9421', 'Unexpected baseline: post_expense(bigint)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.reverse_expense(bigint,text)'::regprocedure)='14cd0e61333afc4ae568dfc49ddf00b8', 'Unexpected baseline: reverse_expense(bigint,text)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.mark_expense_reviewed(bigint,text)'::regprocedure)='410cd5a5493cb55f46c207a308bb7ff5', 'Unexpected baseline: mark_expense_reviewed(bigint,text)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.attach_expense_receipt(bigint,text)'::regprocedure)='de1cc4d2f9eeee1cdcf70f37a6aff979', 'Unexpected baseline: attach_expense_receipt(bigint,text)';
end $baseline$;
CREATE OR REPLACE FUNCTION public.post_payment(p_payment_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare pay public.payments;
begin
  perform erp.require_perm(array['finance.payments']);
  select d.* into pay from public.payments d where d.id=p_payment_id
    and ((auth.uid() is null and erp.is_service_context()) or erp.can_access_branch(d.branch_id,true)) for update;
  if pay.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Payment unavailable in operating scope'); end if;
  if auth.uid() is not null and exists (select 1 from public.payment_lines l join public.financial_accounts fa on fa.id=l.financial_account_id
    where l.payment_id=pay.id and fa.branch_id is not null and not erp.can_access_branch(fa.branch_id,true)) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Payment contains a financial account outside operating scope');
  end if;

  if pay.payment_type in ('OWNER_WITHDRAWAL','OWNER_CONTRIBUTION') then
    perform erp.require_perm(array['owner.transactions']);
  elsif pay.payment_type = 'EMPLOYEE_PAYMENT' then
    perform erp.require_perm(array['accounting.manage','finance.manage']);
  end if;

  perform erp.assert_session_owner(pay.pos_session_id, pay.branch_id);

  return erp.post_payment_core(p_payment_id);
end $function$;

CREATE OR REPLACE FUNCTION public.reverse_payment(p_payment_id bigint, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  pay public.payments; np public.payments; ln record; lg record; v_rem record;
  v_map jsonb := '{}'::jsonb; v_new_line bigint; v_session bigint; v_oj bigint; v_rj bigint; v_note text;
begin
  perform erp.require_perm(array['payment.cancel']);
  select d.* into pay from public.payments d where d.id=p_payment_id
    and ((auth.uid() is null and erp.is_service_context()) or erp.can_access_branch(d.branch_id,true)) for update;
  if pay.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Payment unavailable in operating scope'); end if;
  if auth.uid() is not null and exists (select 1 from public.payment_lines l join public.financial_accounts fa on fa.id=l.financial_account_id
    where l.payment_id=pay.id and fa.branch_id is not null and not erp.can_access_branch(fa.branch_id,true)) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Payment contains a financial account outside operating scope');
  end if;
  if pay.status <> 'POSTED' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا تُعكس إلا دفعة مُرحَّلة (حالتها %s)', pay.status));
  end if;
  if pay.reversal_of_payment_id is not null then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','المستند العكسي لا يُعكس');
  end if;
  if exists (select 1 from public.payments x where x.reversal_of_payment_id = pay.id) then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','الدفعة معكوسة مسبقاً');
  end if;
  -- سلفة منشأة بهذه الدفعة ومستعملة في دفعات مُرحَّلة: اعكس التطبيقات أولاً
  if exists (
    select 1 from public.payment_allocations c join public.payments cp on cp.id = c.payment_id
     where c.allocation_type = 'ADVANCE_APPLICATION' and cp.status = 'POSTED'
       and c.parent_allocation_id in (select a.id from public.payment_allocations a where a.payment_id = pay.id and a.allocation_type = 'ADVANCE')) then
    perform erp.raise_err('ERP22','INVALID_STATE','سلفة هذه الدفعة مستعملة في دفعات مُرحَّلة؛ اعكس التطبيقات أولاً');
  end if;
  -- دفعة استرداد يعتمد عليها مرتجع مُرحَّل
  if exists (select 1 from public.sales_returns r where r.refund_payment_id = pay.id and r.status = 'POSTED')
     or exists (select 1 from public.purchase_returns r where r.refund_payment_id = pay.id and r.status = 'POSTED') then
    perform erp.raise_err('ERP22','INVALID_STATE','هذه الدفعة هي استرداد لمرتجع مُرحَّل ولا تُعكس منفردة');
  end if;
  select j.id into v_oj from public.journal_entries j
   where j.source_type = 'PAYMENT' and j.source_id = pay.id and j.reversal_of_id is null and j.status = 'POSTED' for update;
  if v_oj is null then perform erp.raise_err('ERP22','INVALID_STATE','لا يوجد قيد مُرحَّل لهذه الدفعة'); end if;
  perform erp.assert_period_open(erp.local_date());

  perform erp.pos_lock_payment_sales(pay.id);
  v_session := erp.pos_lock_open_ledger_session(pay.pos_session_id);
  v_note := 'عكس الدفعة #' || pay.id || coalesce(' — ' || nullif(btrim(p_reason), ''), '');
  perform erp.sys_begin();

  insert into public.payments (party_id, branch_id, pos_session_id, payment_type, payment_context, reason_id, status,
                               payment_date, reversal_of_payment_id, notes)
  values (pay.party_id, pay.branch_id, v_session, pay.payment_type, pay.payment_context, pay.reason_id, 'POSTED',
          now(), pay.id, v_note)
  returning * into np;

  -- أسطر معاكسة + حركات مالية معاكسة
  for ln in select * from public.payment_lines where payment_id = pay.id order by id loop
    insert into public.payment_lines (payment_id, financial_account_id, currency_id, amount, direction, line_type,
                                      parent_line_id, payment_method, exchange_rate, notes)
    values (np.id, ln.financial_account_id, ln.currency_id, ln.amount,
            case ln.direction when 'IN' then 'OUT' else 'IN' end, ln.line_type,
            (v_map ->> ln.parent_line_id::text)::bigint, ln.payment_method, ln.exchange_rate, 'عكس السطر #' || ln.id)
    returning id into v_new_line;
    v_map := v_map || jsonb_build_object(ln.id::text, v_new_line);
    insert into public.financial_transactions (financial_account_id, transaction_type, direction, amount, currency_id, pos_session_id,
                                               source_payment_line_id, reference_type, reference_id, transaction_date, notes)
    values (ln.financial_account_id, 'PAYMENT', case ln.direction when 'IN' then 'OUT' else 'IN' end, ln.amount, ln.currency_id,
            coalesce(v_session, erp.pos_lock_open_ledger_session((
              select f.pos_session_id from public.financial_transactions f
              where f.source_payment_line_id = ln.id
            ))), v_new_line, 'PAYMENT', np.id, now(), v_note);
  end loop;

  -- سجل الطرف: قيود معاكسة
  for lg in select * from public.party_ledger_entries where source_type = 'PAYMENT' and source_id = pay.id order by id loop
    perform erp.ledger_add(lg.party_id, lg.currency_id, lg.entry_type, lg.credit, lg.debit, 'PAYMENT', np.id, now());
  end loop;

  -- القيد
  v_rj := erp.reverse_journal(v_oj, erp.local_date(), 'عكس دفعة #' || pay.id);

  update public.payments set status = 'REVERSED' where id = pay.id;

  for v_rem in
    select 'SALE' as k, a.sale_id as id from public.payment_allocations a where a.payment_id = pay.id and a.sale_id is not null
    union select 'PURCHASE', a.purchase_invoice_id from public.payment_allocations a where a.payment_id = pay.id and a.purchase_invoice_id is not null
    union select 'SALE', r.sale_id from public.payment_allocations a join public.sales_returns r on r.id = a.sales_return_id where a.payment_id = pay.id
    union select 'PURCHASE', r.purchase_invoice_id from public.payment_allocations a join public.purchase_returns r on r.id = a.purchase_return_id where a.payment_id = pay.id
  loop
    perform erp.refresh_payment_status(v_rem.k, v_rem.id);
  end loop;

  return jsonb_build_object('payment_id', pay.id, 'reversal_payment_id', np.id, 'reversal_journal_id', v_rj);
end $function$;

CREATE OR REPLACE FUNCTION public.post_expense(p_expense_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  e public.expenses; cat public.expense_categories; fa public.financial_accounts;
  v_rate numeric; v_base_amt numeric; v_jid bigint; v_lines jsonb;
begin
  perform erp.require_perm(array['finance.expenses']);
  select d.* into e from public.expenses d where d.id=p_expense_id
    and ((auth.uid() is null and erp.is_service_context()) or (erp.can_access_branch(d.branch_id,true)
      and exists(select 1 from public.financial_accounts f_scope where f_scope.id=d.financial_account_id and (f_scope.branch_id is null or erp.can_access_branch(f_scope.branch_id,true))))) for update;
  if e.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Expense unavailable in operating scope'); end if;
  if e.status <> 'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يمكن ترحيل مصروف حالته %s', e.status));
  end if;

  select * into cat from public.expense_categories where id = e.expense_category_id;
  if cat.id is null or not cat.is_active or cat.gl_account_id is null then
    perform erp.raise_err('ERP17','REASON_MISMATCH','فئة المصروف غير فعّالة أو غير مرتبطة بحساب محاسبي');
  end if;
  select * into fa from public.financial_accounts where id = e.financial_account_id;
  if fa.id is null or not fa.is_active then
    perform erp.raise_err('ERP20','ACCOUNT_TYPE_INVALID','الحساب المالي غير موجود أو غير فعّال');
  end if;
  if fa.gl_account_id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','الحساب المالي غير مرتبط بحساب محاسبي', 'financial_account_id=' || fa.id);
  end if;
  if fa.currency_id <> e.currency_id then
    perform erp.raise_err('ERP10','CURRENCY_MISMATCH','عملة المصروف يجب أن تساوي عملة الحساب المالي');
  end if;
  if fa.branch_id is not null then perform erp.require_branch(fa.branch_id); end if;
  perform erp.assert_period_open(erp.local_date(e.expense_date));

  v_rate := erp.resolve_rate(e.currency_id, e.exchange_rate, e.expense_date);
  v_base_amt := round(e.amount * v_rate, 4);
  perform erp.sys_begin();

  -- الأثر 1: الحركة المالية
  insert into public.financial_transactions (financial_account_id, transaction_type, direction, amount, currency_id,
                                             source_expense_id, reference_type, reference_id, transaction_date, notes)
  values (fa.id, 'EXPENSE', 'OUT', e.amount, e.currency_id, e.id, 'EXPENSE', e.id, e.expense_date, e.notes);

  -- الأثر 2: القيد
  v_lines := jsonb_build_array(
    erp.jl_line(cat.gl_account_id, null, e.currency_id, v_rate, e.amount, false, v_base_amt, cat.name),
    erp.jl_line(fa.gl_account_id,  null, e.currency_id, v_rate, e.amount, true,  v_base_amt, 'دفع مصروف'));
  v_jid := erp.post_journal(erp.local_date(e.expense_date), e.branch_id, 'مصروف #' || e.id, 'EXPENSE', e.id, v_lines);

  -- تغيير الحالة
  update public.expenses set status = 'POSTED', exchange_rate = v_rate, amount_base = v_base_amt where id = e.id;
  return jsonb_build_object('expense_id', e.id, 'amount', e.amount, 'amount_base', v_base_amt, 'journal_id', v_jid);
end $function$;

CREATE OR REPLACE FUNCTION public.reverse_expense(p_expense_id bigint, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare e public.expenses; ne public.expenses; v_oj bigint; v_rj bigint; v_note text;
begin
  perform erp.require_perm(array['accounting.post']);
  select d.* into e from public.expenses d where d.id=p_expense_id
    and ((auth.uid() is null and erp.is_service_context()) or (erp.can_access_branch(d.branch_id,true)
      and exists(select 1 from public.financial_accounts f_scope where f_scope.id=d.financial_account_id and (f_scope.branch_id is null or erp.can_access_branch(f_scope.branch_id,true))))) for update;
  if e.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Expense unavailable in operating scope'); end if;
  if e.status <> 'POSTED' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يُعكس إلا مصروف مُرحَّل (حالته %s)', e.status));
  end if;
  if e.reversal_of_id is not null then perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','المستند العكسي لا يُعكس'); end if;
  if exists (select 1 from public.expenses x where x.reversal_of_id = e.id) then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','المصروف معكوس مسبقاً');
  end if;
  select j.id into v_oj from public.journal_entries j
   where j.source_type = 'EXPENSE' and j.source_id = e.id and j.reversal_of_id is null and j.status = 'POSTED' for update;
  if v_oj is null then perform erp.raise_err('ERP22','INVALID_STATE','لا يوجد قيد مُرحَّل لهذا المصروف'); end if;
  perform erp.assert_period_open(erp.local_date());

  v_note := 'عكس المصروف #' || e.id || coalesce(' — ' || nullif(btrim(p_reason), ''), '');
  perform erp.sys_begin();
  insert into public.expenses (branch_id, expense_category_id, payee_party_id, reference_number, amount, currency_id, exchange_rate,
                               amount_base, financial_account_id, status, expense_date, notes, reversal_of_id)
  values (e.branch_id, e.expense_category_id, e.payee_party_id, e.reference_number, e.amount, e.currency_id, e.exchange_rate,
          e.amount_base, e.financial_account_id, 'POSTED', now(), v_note, e.id)
  returning * into ne;
  insert into public.financial_transactions (financial_account_id, transaction_type, direction, amount, currency_id,
                                             source_expense_id, reference_type, reference_id, transaction_date, notes)
  values (e.financial_account_id, 'EXPENSE', 'IN', e.amount, e.currency_id, ne.id, 'EXPENSE', ne.id, now(), v_note);
  v_rj := erp.reverse_journal(v_oj, erp.local_date(), 'عكس مصروف #' || e.id);
  update public.expenses set status = 'REVERSED' where id = e.id;
  return jsonb_build_object('expense_id', e.id, 'reversal_expense_id', ne.id, 'reversal_journal_id', v_rj);
end $function$;

CREATE OR REPLACE FUNCTION public.mark_expense_reviewed(p_expense_id bigint, p_note text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare e public.expenses;
begin
  if auth.uid() is null and not erp.is_service_context() then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Login required');
  end if;
  select d.* into e from public.expenses d where d.id=p_expense_id
    and ((auth.uid() is null and erp.is_service_context()) or (erp.can_access_branch(d.branch_id,true) and (erp.has_permission('accounting.manage') or (erp.has_permission('finance.view') and erp.has_permission('finance.expenses'))))) for update;
  if e.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Expense unavailable in operating scope'); end if;
  if e.status <> 'POSTED' then
    perform erp.raise_err('ERP22','INVALID_STATE', format('لا تُراجَع إلا المصروفات المُرحَّلة (حالته %s)', e.status));
  end if;
  if e.reversal_of_id is not null then
    perform erp.raise_err('ERP22','INVALID_STATE','المستند العكسي لا يُراجَع');
  end if;
  if e.reviewed_at is not null then
    perform erp.raise_err('ERP22','INVALID_STATE','المصروف مراجَع مسبقاً');
  end if;
  perform erp.sys_begin();
  update public.expenses set reviewed_by = auth.uid(), reviewed_at = now(), review_note = nullif(btrim(p_note), '')
   where id = e.id;
  return jsonb_build_object('expense_id', e.id, 'reviewed_by', auth.uid(), 'reviewed_at', now());
end $function$;

CREATE OR REPLACE FUNCTION public.attach_expense_receipt(p_expense_id bigint, p_path text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  e public.expenses;
  v_path text := btrim(coalesce(p_path, ''));
begin
  if auth.uid() is null and not erp.is_service_context() then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Login required');
  end if;
  select d.* into e from public.expenses d where d.id=p_expense_id
    and ((auth.uid() is null and erp.is_service_context()) or (erp.can_access_branch(d.branch_id,true) and (d.created_by=auth.uid() or erp.has_permission('finance.expenses')))) for update;
  if e.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Expense unavailable in operating scope'); end if;

  if e.status <> 'POSTED' then
    perform erp.raise_err('ERP22','INVALID_STATE', format('لا يُرفق إيصال إلا بمصروف مُرحَّل (حالته %s)', e.status));
  end if;
  if e.reversal_of_id is not null then
    perform erp.raise_err('ERP22','INVALID_STATE','المستند العكسي لا يُرفق به إيصال');
  end if;
  if e.reviewed_at is not null then
    perform erp.raise_err('ERP22','INVALID_STATE','المصروف مراجَع ولا تُعدَّل صورة إيصاله');
  end if;

  if v_path = '' or v_path like '/%' or v_path like '%..%' or position('\' in v_path) > 0 or length(v_path) > 500 then
    perform erp.raise_err('ERP22','INVALID_STATE','مسار صورة الإيصال غير صالح');
  end if;
  if split_part(v_path, '/', 1) <> e.branch_id::text or split_part(v_path, '/', 2) = '' then
    perform erp.raise_err('ERP22','INVALID_STATE','مسار الإيصال يجب أن يبدأ برقم فرع المصروف (branch_id/اسم-الملف)',
                          format('expected_prefix=%s/;path=%s', e.branch_id, v_path));
  end if;
  if not exists (select 1 from storage.objects o where o.bucket_id = 'expense-receipts' and o.name = v_path) then
    perform erp.raise_err('ERP22','INVALID_STATE','الملف غير موجود داخل bucket expense-receipts؛ ارفعه أولاً', 'path=' || v_path);
  end if;

  if e.receipt_image_path is not distinct from v_path then
    return jsonb_build_object('expense_id', e.id, 'receipt_image_path', v_path, 'replaced', false, 'changed', false);
  end if;

  perform erp.sys_begin();
  update public.expenses set receipt_image_path = v_path where id = e.id;
  insert into public.audit_logs (user_id, action, entity_type, entity_id, old_values, new_values)
  values (auth.uid(), 'UPDATE', 'expenses', e.id::text,
          jsonb_build_object('receipt_image_path', e.receipt_image_path),
          jsonb_build_object('operation', 'ATTACH_RECEIPT', 'receipt_image_path', v_path));
  return jsonb_build_object('expense_id', e.id, 'receipt_image_path', v_path,
                            'replaced', e.receipt_image_path is not null, 'changed', true);
end $function$;
notify pgrst, 'reload schema';
