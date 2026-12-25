-- FX phase 0 rollback; original function bodies and triggers captured from the live test database.
begin;

-- Drop triggers first so their new functions can be removed without CASCADE.
do $$ declare r record; begin for r in select tgname from pg_trigger where tgrelid='public.exchange_rates'::regclass and not tgisinternal loop execute format('drop trigger if exists %I on public.exchange_rates',r.tgname); end loop; end $$;
do $$ declare r record; begin for r in select tgname from pg_trigger where tgrelid='public.sales'::regclass and not tgisinternal loop execute format('drop trigger if exists %I on public.sales',r.tgname); end loop; end $$;
do $$ declare r record; begin for r in select tgname from pg_trigger where tgrelid='public.sale_items'::regclass and not tgisinternal loop execute format('drop trigger if exists %I on public.sale_items',r.tgname); end loop; end $$;
do $$ declare r record; begin for r in select tgname from pg_trigger where tgrelid='public.expenses'::regclass and not tgisinternal loop execute format('drop trigger if exists %I on public.expenses',r.tgname); end loop; end $$;
do $$ declare r record; begin for r in select tgname from pg_trigger where tgrelid='public.purchase_invoices'::regclass and not tgisinternal loop execute format('drop trigger if exists %I on public.purchase_invoices',r.tgname); end loop; end $$;
do $$ declare r record; begin for r in select tgname from pg_trigger where tgrelid='public.payment_lines'::regclass and not tgisinternal loop execute format('drop trigger if exists %I on public.payment_lines',r.tgname); end loop; end $$;
do $$ declare r record; begin for r in select tgname from pg_trigger where tgrelid='public.payment_allocations'::regclass and not tgisinternal loop execute format('drop trigger if exists %I on public.payment_allocations',r.tgname); end loop; end $$;
do $$ declare r record; begin for r in select tgname from pg_trigger where tgrelid='public.money_transfers'::regclass and not tgisinternal loop execute format('drop trigger if exists %I on public.money_transfers',r.tgname); end loop; end $$;

drop function if exists public.get_purchase_fx_rate(bigint,date,bigint);
drop function if exists erp.resolve_purchase_rate(bigint,numeric,timestamp with time zone,text,bigint,uuid);
drop function if exists erp.fx_max_deviation_percent(bigint,uuid);
drop function if exists erp.fx_max_age_hours(bigint,uuid);
drop function if exists erp.fx_rate_approval_guard();
drop function if exists erp.sale_header_fx_guard();
drop function if exists erp.sale_item_fx_guard();
drop function if exists erp.expense_fx_guard();
drop function if exists erp.purchase_invoice_fx_guard();
drop function if exists erp.payment_line_fx_guard();
drop function if exists erp.payment_allocation_fx_guard();
drop function if exists erp.money_transfer_fx_guard();

alter table public.purchase_invoices
  drop constraint if exists purchase_invoice_manual_fx_metadata_ck,
  drop constraint if exists purchase_invoice_manual_fx_reference_fk,
  drop constraint if exists purchase_invoice_manual_fx_user_fk,
  drop column if exists exchange_rate_reason,
  drop column if exists exchange_rate_reference,
  drop column if exists exchange_rate_reference_id,
  drop column if exists exchange_rate_set_by;

alter table public.sales alter column exchange_rate set default 1;
alter table public.expenses alter column exchange_rate set default 1;
alter table public.purchase_invoices alter column exchange_rate set default 1;

drop policy if exists p_delete on public.exchange_rates;
create policy p_delete on public.exchange_rates for delete to authenticated
using ((select erp.has_any_permission('{fx.rate.manage,fx.rate.manual}'::text[])));
drop policy if exists p_insert on public.exchange_rates;
create policy p_insert on public.exchange_rates for insert to authenticated
with check ((select erp.has_any_permission('{fx.rate.manage,fx.rate.manual}'::text[])));
drop policy if exists p_read on public.exchange_rates;
create policy p_read on public.exchange_rates for select to authenticated using (true);
drop policy if exists p_update on public.exchange_rates;
create policy p_update on public.exchange_rates for update to authenticated
using ((select erp.has_any_permission('{fx.rate.manage,fx.rate.manual}'::text[])))
with check ((select erp.has_any_permission('{fx.rate.manage,fx.rate.manual}'::text[])));

CREATE OR REPLACE FUNCTION erp.exchange_rate_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
  if tg_op = 'DELETE' then
    perform erp.raise_err('ERP06','FX_RATE_IMMUTABLE','أسعار الصرف لا تُحذف — أضف سعراً جديداً أو أوقف السعر (is_approved = false)');
  end if;
  if (to_jsonb(new) - array['is_approved','note','updated_at']) is distinct from
     (to_jsonb(old) - array['is_approved','note','updated_at']) then
    perform erp.raise_err('ERP06','FX_RATE_IMMUTABLE','أسعار الصرف لا تُعدَّل — أضف سعراً جديداً');
  end if;
  return new;
end $function$


CREATE OR REPLACE FUNCTION erp.get_rate(p_from bigint, p_to bigint, p_at timestamp with time zone DEFAULT now())
 RETURNS numeric
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select case when p_from = p_to then 1::numeric else (
    select case when e.from_currency_id = p_from then e.rate else 1 / e.rate end
    from public.exchange_rates e
    where e.is_approved and e.rate_date <= p_at
      and ((e.from_currency_id = p_from and e.to_currency_id = p_to)
        or (e.from_currency_id = p_to   and e.to_currency_id = p_from))
    order by e.rate_date desc
    limit 1
  ) end;
$function$


CREATE OR REPLACE FUNCTION erp.money_transfer_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_from bigint; v_to bigint;
begin
  select fa.currency_id into v_from from public.financial_accounts fa where fa.id = new.from_account_id;
  select fa.currency_id into v_to from public.financial_accounts fa where fa.id = new.to_account_id;
  if v_from = v_to then
    if new.from_amount <> new.to_amount or (new.exchange_rate is not null and new.exchange_rate <> 1) then
      perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','الحسابان بنفس العملة: يجب تساوي المبلغين وألا يوجد سعر صرف');
    end if;
  elsif new.exchange_rate is null then
    perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','الحسابان بعملتين مختلفتين: سعر الصرف الفعلي مطلوب');
  end if;
  return new;
end $function$


CREATE OR REPLACE FUNCTION erp.payment_allocation_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_cur bigint; v_line public.payment_lines; v_parent public.payment_allocations;
begin
  v_cur := case
    when new.sale_id is not null then (select s.currency_id from public.sales s where s.id = new.sale_id)
    when new.purchase_invoice_id is not null then (select p.currency_id from public.purchase_invoices p where p.id = new.purchase_invoice_id)
    when new.sales_return_id is not null then (select r.currency_id from public.sales_returns r where r.id = new.sales_return_id)
    when new.purchase_return_id is not null then (select r.currency_id from public.purchase_returns r where r.id = new.purchase_return_id)
  end;
  if v_cur is not null and v_cur <> new.debt_currency_id then
    perform erp.raise_err('ERP10','CURRENCY_MISMATCH','عملة الدين يجب أن تساوي عملة المستند المسدَّد');
  end if;
  if new.payment_line_id is not null then
    select * into v_line from public.payment_lines where id = new.payment_line_id;
    if v_line.payment_id <> new.payment_id then
      perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','سطر الدفع لا يتبع نفس الدفعة');
    end if;
    if v_line.currency_id <> new.source_currency_id then
      perform erp.raise_err('ERP10','CURRENCY_MISMATCH','عملة المصدر يجب أن تساوي عملة سطر الدفع');
    end if;
  end if;
  if new.parent_allocation_id is not null then
    select * into v_parent from public.payment_allocations where id = new.parent_allocation_id;
    if v_parent.allocation_type is distinct from 'ADVANCE' then
      perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','التخصيص الأصل يجب أن يكون من نوع ADVANCE');
    end if;
  end if;
  return new;
end $function$


CREATE OR REPLACE FUNCTION erp.payment_line_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_pid bigint;
begin
  if new.parent_line_id is not null then
    select l.payment_id into v_pid from public.payment_lines l where l.id = new.parent_line_id;
    if v_pid is distinct from new.payment_id then
      perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','سطر الأصل يجب أن يتبع نفس الدفعة');
    end if;
  end if;
  return new;
end $function$


CREATE OR REPLACE FUNCTION erp.post_payment_core(p_payment_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  pay public.payments; ln record; al record; rs public.payment_reasons; v_par record; v_rem record;
  v_base bigint := erp.base_currency_id(); v_date date; v_exp text; v_pdir text;
  v_rate numeric; v_amt_base numeric; v_lines jsonb := '[]'::jsonb;
  v_net_in numeric := 0; v_alloc_sum numeric := 0; v_nlines int := 0; v_nalloc int := 0;
  v_party bigint; v_docrate numeric; v_doc_cur bigint; v_doc_party bigint; v_doc_status text; v_doc_kind text; v_acct bigint;
  v_line_rate numeric; v_credit boolean; v_dbase numeric; v_plugged boolean := false; v_used numeric;
  v_dr numeric; v_cr numeric; v_diff numeric; v_jid bigint; v_ref_total numeric; v_ret_total numeric;
  v_tol_d numeric;
begin
  select * into pay from public.payments where id = p_payment_id for update;
  if pay.id is null then perform erp.raise_err('ERP22','INVALID_STATE','الدفعة غير موجودة'); end if;
  perform erp.require_perm(array['finance.payments']);
  perform erp.require_branch(pay.branch_id);
  if pay.status <> 'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يمكن ترحيل دفعة حالتها %s', pay.status));
  end if;
  perform erp.assert_session_open(pay.pos_session_id);
  v_date := erp.local_date(pay.payment_date);
  perform erp.sys_begin();

  if pay.payment_type in ('EMPLOYEE_PAYMENT','OWNER_WITHDRAWAL','OWNER_CONTRIBUTION') then
    select * into rs from public.payment_reasons where id = pay.reason_id;
    if rs.id is null or rs.gl_account_id is null then
      perform erp.raise_err('ERP17','REASON_MISMATCH','هذا النوع من الدفعات يتطلب سبباً مرتبطاً بحساب محاسبي');
    end if;
    if exists (select 1 from public.payment_allocations where payment_id = pay.id) then
      perform erp.raise_err('ERP22','INVALID_STATE','لا تُخصَّص هذه الدفعة على مستندات');
    end if;
  end if;
  if not exists (select 1 from public.payment_lines where payment_id = pay.id)
     and not exists (select 1 from public.payment_allocations where payment_id = pay.id and allocation_type = 'ADVANCE_APPLICATION') then
    perform erp.raise_err('ERP22','INVALID_STATE','الدفعة بلا أسطر نقدية');
  end if;

  -- ===== الأسطر النقدية =====
  for ln in
    select l.*, f.gl_account_id as f_gl, f.is_active as f_active
      from public.payment_lines l join public.financial_accounts f on f.id = l.financial_account_id
     where l.payment_id = pay.id order by l.id
  loop
    v_nlines := v_nlines + 1;
    if ln.line_type = 'CHANGE_GIVEN' then
      select direction into v_pdir from public.payment_lines where id = ln.parent_line_id;
      if ln.direction = v_pdir then
        perform erp.raise_err('ERP22','INVALID_STATE','اتجاه سطر الباقي يجب أن يعاكس اتجاه السطر الأصل', 'line_id=' || ln.id);
      end if;
    else
      v_exp := case pay.payment_type
        when 'CUSTOMER_RECEIPT' then 'IN' when 'SUPPLIER_PAYMENT' then 'OUT' when 'EMPLOYEE_PAYMENT' then 'OUT'
        when 'OWNER_WITHDRAWAL' then 'OUT' when 'OWNER_CONTRIBUTION' then 'IN'
        when 'REFUND' then case ln.line_type when 'CUSTOMER_REFUND' then 'OUT' when 'SUPPLIER_REFUND' then 'IN' end end;
      if v_exp is null or ln.direction <> v_exp then
        perform erp.raise_err('ERP22','INVALID_STATE', format('اتجاه السطر لا يناسب نوع الدفعة %s', pay.payment_type), 'line_id=' || ln.id);
      end if;
    end if;
    if not ln.f_active then perform erp.raise_err('ERP20','ACCOUNT_TYPE_INVALID','الحساب المالي غير فعّال', 'line_id=' || ln.id); end if;
    if ln.f_gl is null then perform erp.raise_err('ERP22','INVALID_STATE','الحساب المالي غير مرتبط بحساب محاسبي', 'financial_account_id=' || ln.financial_account_id); end if;

    v_rate := erp.resolve_rate(ln.currency_id, ln.exchange_rate, pay.payment_date);
    v_amt_base := round(ln.amount * v_rate, 4);
    update public.payment_lines set exchange_rate = v_rate where id = ln.id;
    insert into public.financial_transactions (financial_account_id, transaction_type, direction, amount, currency_id, pos_session_id,
                                               source_payment_line_id, reference_type, reference_id, transaction_date, notes)
    values (ln.financial_account_id, 'PAYMENT', ln.direction, ln.amount, ln.currency_id, pay.pos_session_id,
            ln.id, 'PAYMENT', pay.id, pay.payment_date, ln.notes);
    v_lines := v_lines || erp.jl_line(ln.f_gl, null, ln.currency_id, v_rate, ln.amount, ln.direction = 'OUT', v_amt_base, 'حركة نقدية');
    v_net_in := v_net_in + case when ln.direction = 'IN' then v_amt_base else -v_amt_base end;
    if rs.id is not null then
      v_lines := v_lines || erp.jl_line(rs.gl_account_id, pay.party_id, ln.currency_id, v_rate, ln.amount, ln.direction = 'IN', v_amt_base, rs.name);
    end if;
  end loop;

  -- ===== التخصيصات =====
  if rs.id is null then
    for al in
      select a.*, l.direction as l_dir, l.line_type as l_type, l.exchange_rate as l_rate
        from public.payment_allocations a left join public.payment_lines l on l.id = a.payment_line_id
       where a.payment_id = pay.id order by a.id
    loop
      v_nalloc := v_nalloc + 1;
      -- مطابقة النوع مع نوع الدفعة
      if not ( (pay.payment_type = 'CUSTOMER_RECEIPT' and ((al.allocation_type = 'DEBT' and al.sale_id is not null) or al.allocation_type = 'ADVANCE'
                                                            or (al.allocation_type = 'ADVANCE_APPLICATION' and al.sale_id is not null)))
            or (pay.payment_type = 'SUPPLIER_PAYMENT' and ((al.allocation_type = 'DEBT' and al.purchase_invoice_id is not null) or al.allocation_type = 'ADVANCE'
                                                            or (al.allocation_type = 'ADVANCE_APPLICATION' and al.purchase_invoice_id is not null)))
            or (pay.payment_type = 'REFUND' and al.allocation_type = 'REFUND'
                and ((al.l_type = 'CUSTOMER_REFUND' and al.sales_return_id is not null) or (al.l_type = 'SUPPLIER_REFUND' and al.purchase_return_id is not null))) ) then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','نوع التخصيص أو المستند لا يناسب نوع الدفعة', 'allocation_id=' || al.id);
      end if;
      if al.allocation_type = 'ADVANCE_APPLICATION' then
        if al.payment_line_id is not null then perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','تطبيق السلفة لا يرتبط بسطر نقدي'); end if;
      elsif al.payment_line_id is null then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','التخصيص يتطلب سطر دفع', 'allocation_id=' || al.id);
      end if;

      -- بيانات المستند
      v_doc_party := null; v_docrate := null; v_doc_cur := null; v_doc_status := null; v_acct := null;
      if al.sale_id is not null then
        select s.currency_id, s.exchange_rate, s.doc_status, c.party_id into v_doc_cur, v_docrate, v_doc_status, v_doc_party
          from public.sales s left join public.customers c on c.id = s.customer_id where s.id = al.sale_id;
        v_acct := erp.gl('AR_CUSTOMERS', pay.branch_id);
      elsif al.purchase_invoice_id is not null then
        select p.currency_id, p.exchange_rate, p.doc_status, sp.party_id into v_doc_cur, v_docrate, v_doc_status, v_doc_party
          from public.purchase_invoices p left join public.suppliers sp on sp.id = p.supplier_id where p.id = al.purchase_invoice_id;
        v_acct := erp.gl('AP_SUPPLIERS', pay.branch_id);
      elsif al.sales_return_id is not null then
        select r.currency_id, s.exchange_rate, r.status, c.party_id into v_doc_cur, v_docrate, v_doc_status, v_doc_party
          from public.sales_returns r join public.sales s on s.id = r.sale_id left join public.customers c on c.id = s.customer_id where r.id = al.sales_return_id;
        v_acct := erp.gl('AR_CUSTOMERS', pay.branch_id);
      elsif al.purchase_return_id is not null then
        select r.currency_id, p.exchange_rate, r.status, sp.party_id into v_doc_cur, v_docrate, v_doc_status, v_doc_party
          from public.purchase_returns r join public.purchase_invoices p on p.id = r.purchase_invoice_id left join public.suppliers sp on sp.id = p.supplier_id where r.id = al.purchase_return_id;
        v_acct := erp.gl('AP_SUPPLIERS', pay.branch_id);
      end if;
      if al.allocation_type in ('DEBT','ADVANCE_APPLICATION') and v_doc_status is distinct from 'POSTED' then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','لا يُسدَّد إلا مستند مُرحَّل', 'allocation_id=' || al.id);
      end if;
      if al.allocation_type = 'REFUND' and v_doc_status not in ('DRAFT','POSTED') then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','المرتجع ملغى', 'allocation_id=' || al.id);
      end if;
      v_party := coalesce(al.party_id, pay.party_id, v_doc_party);
      if v_doc_party is not null and v_party is distinct from v_doc_party then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','طرف الدفعة لا يطابق طرف المستند', 'allocation_id=' || al.id);
      end if;

      -- اتساق العملات والمبالغ
      if al.allocation_type = 'ADVANCE' then
        if al.debt_currency_id <> al.source_currency_id or abs(al.settled_amount - al.source_amount) > 0.0001 then
          perform erp.raise_err('ERP10','CURRENCY_MISMATCH','السلفة تُسجَّل بعملة الدفع نفسها', 'allocation_id=' || al.id);
        end if;
        if v_party is null then perform erp.raise_err('ERP22','INVALID_STATE','السلفة تتطلب طرفاً محدداً'); end if;
      elsif al.source_currency_id = al.debt_currency_id then
        if abs(al.settled_amount - al.source_amount) > 0.0001 then
          perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','المبلغ المسدَّد يختلف عن مبلغ المصدر بنفس العملة', 'allocation_id=' || al.id);
        end if;
      else
        v_tol_d := erp.rounding_tolerance(al.debt_currency_id) + 0.0001;
        if al.exchange_rate is null or abs(al.settled_amount - al.source_amount * al.exchange_rate) > v_tol_d then
          perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','سعر الصرف لا يطابق مبلغي التخصيص', 'allocation_id=' || al.id);
        end if;
      end if;

      if al.allocation_type = 'ADVANCE_APPLICATION' then
        select pa.*, pl.exchange_rate as p_rate, pp.status as p_status, pp.payment_type as p_ptype,
               coalesce(pa.party_id, pp.party_id) as p_party
          into v_par
          from public.payment_allocations pa join public.payments pp on pp.id = pa.payment_id
          left join public.payment_lines pl on pl.id = pa.payment_line_id
         where pa.id = al.parent_allocation_id;
        if v_par.id is null or v_par.p_status <> 'POSTED' or v_par.p_ptype <> pay.payment_type
           or v_par.p_party is distinct from v_party or v_par.source_currency_id <> al.source_currency_id then
          perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','السلفة الأصل غير صالحة للتطبيق (غير مُرحَّلة/طرف/عملة/نوع)', 'allocation_id=' || al.id);
        end if;
        select coalesce(sum(c.source_amount), 0) into v_used
          from public.payment_allocations c join public.payments cp on cp.id = c.payment_id
         where c.parent_allocation_id = v_par.id and c.allocation_type = 'ADVANCE_APPLICATION' and cp.status = 'POSTED';
        if v_used + al.source_amount > v_par.source_amount + 0.0001 then
          perform erp.raise_err('ERP22','INVALID_STATE','المبلغ المطبَّق يتجاوز رصيد السلفة', format('advance=%s;used=%s;requested=%s', v_par.source_amount, v_used, al.source_amount));
        end if;
        -- سطر السلفة (استهلاك) مقابل سطر الذمة
        v_lines := v_lines
          || erp.jl_line(erp.gl(case when pay.payment_type = 'CUSTOMER_RECEIPT' then 'CUSTOMER_ADVANCES' else 'SUPPLIER_ADVANCES' end, pay.branch_id),
                         v_party, al.source_currency_id, v_par.p_rate, al.source_amount, pay.payment_type <> 'CUSTOMER_RECEIPT',
                         round(al.source_amount * v_par.p_rate, 4), 'تطبيق سلفة')
          || erp.jl_line(v_acct, v_party, al.debt_currency_id, v_docrate, al.settled_amount, pay.payment_type = 'CUSTOMER_RECEIPT',
                         round(al.settled_amount * v_docrate, 4), 'تسديد بسلفة', not v_plugged);
        v_plugged := true;
        if pay.payment_type = 'CUSTOMER_RECEIPT' then
          perform erp.ledger_add(v_party, al.source_currency_id, 'ADVANCE', al.source_amount, 0, 'PAYMENT', pay.id, pay.payment_date);
          perform erp.ledger_add(v_party, al.debt_currency_id, 'PAYMENT', 0, al.settled_amount, 'PAYMENT', pay.id, pay.payment_date);
        else
          perform erp.ledger_add(v_party, al.source_currency_id, 'ADVANCE', 0, al.source_amount, 'PAYMENT', pay.id, pay.payment_date);
          perform erp.ledger_add(v_party, al.debt_currency_id, 'PAYMENT', al.settled_amount, 0, 'PAYMENT', pay.id, pay.payment_date);
        end if;
      else
        v_line_rate := al.l_rate;
        v_alloc_sum := v_alloc_sum + case when al.l_dir = 'IN' then 1 else -1 end * round(al.source_amount * v_line_rate, 4);
        v_credit := (al.l_dir = 'IN');
        if al.allocation_type = 'ADVANCE' then
          v_lines := v_lines || erp.jl_line(erp.gl(case when pay.payment_type = 'CUSTOMER_RECEIPT' then 'CUSTOMER_ADVANCES' else 'SUPPLIER_ADVANCES' end, pay.branch_id),
                                            v_party, al.source_currency_id, v_line_rate, al.source_amount, v_credit,
                                            round(al.source_amount * v_line_rate, 4), 'سلفة', not v_plugged);
          perform erp.ledger_add(v_party, al.source_currency_id, 'ADVANCE', case when v_credit then 0 else al.source_amount end,
                                 case when v_credit then al.source_amount else 0 end, 'PAYMENT', pay.id, pay.payment_date);
        else
          v_lines := v_lines || erp.jl_line(v_acct, v_party, al.debt_currency_id, v_docrate, al.settled_amount, v_credit,
                                            round(al.settled_amount * v_docrate, 4), 'تسوية ذمة', not v_plugged);
          perform erp.ledger_add(v_party, al.debt_currency_id, 'PAYMENT', case when v_credit then 0 else al.settled_amount end,
                                 case when v_credit then al.settled_amount else 0 end, 'PAYMENT', pay.id, pay.payment_date);
        end if;
        v_plugged := true;
      end if;
    end loop;

    -- كل مبلغ نقدي يجب أن يكون مخصَّصاً بالكامل (بقيمة الأساس، بعد احتساب الباقي)
    if v_nlines > 0 and abs(v_net_in - v_alloc_sum) > 0.02 then
      perform erp.raise_err('ERP22','INVALID_STATE','المبالغ النقدية غير مخصَّصة بالكامل على مستندات/سلفة',
        format('cash_net_base=%s;allocated_base=%s', v_net_in, v_alloc_sum));
    end if;

    -- عدم تجاوز المستحق
    for v_rem in
      select 'SALE' as k, sale_id as id, sum(settled_amount) as s from public.payment_allocations
       where payment_id = pay.id and sale_id is not null and allocation_type in ('DEBT','ADVANCE_APPLICATION') group by sale_id
      union all
      select 'PURCHASE', purchase_invoice_id, sum(settled_amount) from public.payment_allocations
       where payment_id = pay.id and purchase_invoice_id is not null and allocation_type in ('DEBT','ADVANCE_APPLICATION') group by purchase_invoice_id
    loop
      select o_due, o_paid, o_cur into v_ret_total, v_ref_total, v_doc_cur from erp.doc_due_paid(v_rem.k, v_rem.id);
      if v_rem.s > (v_ret_total - v_ref_total) + erp.rounding_tolerance(v_doc_cur) then
        perform erp.raise_err('ERP22','INVALID_STATE','المبلغ المخصَّص يتجاوز المتبقي على المستند',
          format('doc=%s:%s;remaining=%s;allocated=%s', v_rem.k, v_rem.id, v_ret_total - v_ref_total, v_rem.s));
      end if;
    end loop;
  end if;

  -- ===== فروقات الصرف: ما يتبقى من عدم توازن الأساس بعد التقييم التاريخي للذمم =====
  select coalesce(sum((e ->> 'db')::numeric), 0), coalesce(sum((e ->> 'cb')::numeric), 0) into v_dr, v_cr from jsonb_array_elements(v_lines) e;
  v_diff := v_dr - v_cr;
  if v_diff > 0.001 then
    v_lines := v_lines || erp.jl_line(erp.gl('FX_GAIN', pay.branch_id), null, v_base, 1, v_diff, true, v_diff, 'أرباح فروق العملة');
  elsif v_diff < -0.001 then
    v_lines := v_lines || erp.jl_line(erp.gl('FX_LOSS', pay.branch_id), null, v_base, 1, -v_diff, false, -v_diff, 'خسائر فروق العملة');
  end if;

  v_jid := erp.post_journal(v_date, pay.branch_id, 'دفعة #' || pay.id, 'PAYMENT', pay.id, v_lines);
  update public.payments set status = 'POSTED' where id = pay.id;

  for v_rem in
    select distinct 'SALE' as k, sale_id as id from public.payment_allocations where payment_id = pay.id and sale_id is not null
    union select 'PURCHASE', purchase_invoice_id from public.payment_allocations where payment_id = pay.id and purchase_invoice_id is not null
  loop
    perform erp.refresh_payment_status(v_rem.k, v_rem.id);
  end loop;

  return jsonb_build_object('payment_id', pay.id, 'lines', v_nlines, 'allocations', v_nalloc,
    'fx_difference_base', round(v_diff, 4), 'journal_id', v_jid);
end $function$


CREATE OR REPLACE FUNCTION erp.resolve_rate(p_currency bigint, p_given numeric DEFAULT NULL::numeric, p_at timestamp with time zone DEFAULT now())
 RETURNS numeric
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_base bigint := erp.base_currency_id(); v_rate numeric;
begin
  if p_currency = v_base then return 1; end if;
  if p_given is not null and p_given > 0 then return p_given; end if;
  v_rate := erp.get_rate(p_currency, v_base, p_at);
  if v_rate is null then
    perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','لا يوجد سعر صرف معتمد لهذه العملة مقابل العملة الأساسية', format('currency_id=%s', p_currency));
  end if;
  return v_rate;
end $function$


CREATE OR REPLACE FUNCTION erp.sale_header_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if auth.uid() is not null and not erp.sys_active() then
    if (new.discount > 0 or new.discount_id is not null)
       and (tg_op = 'INSERT' or new.discount is distinct from old.discount or new.discount_id is distinct from old.discount_id)
       and not erp.has_any_permission(array['sales.discount']) then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك صلاحية منح الخصم','sales.discount');
    end if;

    if new.pos_session_id is not null
       and (tg_op = 'INSERT' or new.pos_session_id is distinct from old.pos_session_id) then
      perform erp.assert_session_owner(new.pos_session_id, new.branch_id);
    end if;

    -- قائمة الأسعار: تُملأ افتراضياً لفواتير POS/PHONE الجديدة إن لم تُرسَل
    if tg_op = 'INSERT' and new.price_list_id is null and new.channel in ('POS','PHONE') then
      new.price_list_id := erp.default_price_list_id(new.branch_id, new.pos_terminal_id);
      if new.price_list_id is null then
        perform erp.raise_err('ERP23','PRICE_LIST_NOT_ALLOWED',
          'لا توجد قائمة أسعار مسموحة لك على هذه النقطة. اطلب من المدير ربطك بقائمة أسعار');
      end if;
    end if;

    if new.price_list_id is not null
       and (tg_op = 'INSERT' or new.price_list_id is distinct from old.price_list_id)
       and not exists (select 1 from erp.allowed_price_list_ids(new.branch_id, new.pos_terminal_id) a(id) where a.id = new.price_list_id) then
      perform erp.raise_err('ERP23','PRICE_LIST_NOT_ALLOWED',
        'قائمة الأسعار المحددة غير مسموحة لك أو لنقطة البيع', format('price_list_id=%s', new.price_list_id));
    end if;
  end if;
  return new;
end $function$


CREATE OR REPLACE FUNCTION erp.sale_item_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_cur bigint; v_branch bigint; v_pl bigint;
  v_sellable boolean; v_active boolean; v_wbranch bigint;
  v_res_amt numeric; v_cap numeric; v_tol numeric; v_unit_tol numeric;
begin
  select s.currency_id, s.branch_id, s.price_list_id into v_cur, v_branch, v_pl
    from public.sales s where s.id = new.sale_id;
  select w.is_sellable, w.is_active, w.branch_id into v_sellable, v_active, v_wbranch
    from public.warehouses w where w.id = new.warehouse_id;
  if not coalesce(v_sellable, false) or not coalesce(v_active, false) then
    perform erp.raise_err('ERP11','WAREHOUSE_NOT_SELLABLE','المستودع غير قابل للبيع (تالف/مرتجعات/مركزي) أو غير فعّال',
      format('warehouse_id=%s', new.warehouse_id));
  end if;
  if v_wbranch is distinct from v_branch then
    perform erp.raise_err('ERP11','WAREHOUSE_NOT_SELLABLE','لا يمكن البيع إلا من مستودع تابع لفرع الفاتورة',
      format('warehouse_id=%s;sale_branch=%s', new.warehouse_id, v_branch));
  end if;
  if new.list_price_currency_id <> v_cur and new.price_exchange_rate is null then
    perform erp.raise_err('ERP19','PRICE_RATE_REQUIRED','عملة السعر تختلف عن عملة الفاتورة، يلزم سعر الصرف (price_exchange_rate)');
  end if;

  if auth.uid() is not null and not erp.sys_active() then
    -- صلاحية الخصم
    if (new.discount > 0 or new.discount_id is not null)
       and (tg_op = 'INSERT' or new.discount is distinct from old.discount or new.discount_id is distinct from old.discount_id)
       and not erp.has_any_permission(array['sales.discount']) then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك صلاحية منح الخصم','sales.discount');
    end if;

    -- التكلفة لا تأتي من العميل: تُحسب عند الترحيل من المتوسط
    new.unit_cost := null;
    new.unit_cost_currency_id := null;

    -- فحص السعر: لا يُعدَّل سعر السطر لأحد، والتخفيض بالخصم فقط
    if v_pl is not null
       and (tg_op = 'INSERT'
            or new.variant_id is distinct from old.variant_id
            or new.list_price is distinct from old.list_price
            or new.list_price_currency_id is distinct from old.list_price_currency_id
            or new.unit_price is distinct from old.unit_price
            or new.price_exchange_rate is distinct from old.price_exchange_rate) then
      select r.amount into v_res_amt
        from public.resolve_price(new.variant_id, v_pl, new.list_price_currency_id, now()) r;
      if v_res_amt is null then
        perform erp.raise_err('ERP25','PRICE_NOT_FOUND',
          'لا يوجد سعر لهذا الصنف في قائمة الأسعار المحددة، ولا يمكن بيعه قبل تحديد سعره',
          format('variant_id=%s;price_list_id=%s', new.variant_id, v_pl));
      end if;
      v_tol := erp.rounding_tolerance(new.list_price_currency_id);
      if abs(new.list_price - v_res_amt) > v_tol then
        perform erp.raise_err('ERP24','PRICE_MISMATCH',
          format('سعر السطر لا يطابق سعر القائمة (المعتمد %s). لا يجوز تعديل السعر، استخدم الخصم', trim_scale(v_res_amt)),
          format('variant_id=%s;expected=%s;given=%s', new.variant_id, v_res_amt, new.list_price));
      end if;
      v_unit_tol := erp.rounding_tolerance(v_cur);
      if new.list_price_currency_id = v_cur then
        if abs(new.unit_price - new.list_price) > v_unit_tol then
          perform erp.raise_err('ERP24','PRICE_MISMATCH',
            'سعر الوحدة لا يطابق سعر القائمة. لا يجوز تعديل السعر، استخدم الخصم',
            format('list_price=%s;unit_price=%s', new.list_price, new.unit_price));
        end if;
      elsif abs(new.unit_price - new.list_price * new.price_exchange_rate) > v_unit_tol
        and abs(new.unit_price - new.list_price / nullif(new.price_exchange_rate, 0)) > v_unit_tol then
        perform erp.raise_err('ERP24','PRICE_MISMATCH',
          'سعر الوحدة لا يطابق سعر القائمة بعد التحويل بسعر الصرف. لا يجوز تعديل السعر، استخدم الخصم',
          format('list_price=%s;rate=%s;unit_price=%s', new.list_price, new.price_exchange_rate, new.unit_price));
      end if;
    end if;

    -- سقف الخصم على السطر
    if new.discount > 0 and not erp.has_any_permission(array['discount.exceptional']) then
      v_cap := erp.discount_cap_percent(v_branch);
      if v_cap is not null
         and new.discount > round(v_cap / 100 * new.quantity * new.unit_price, 4) + erp.rounding_tolerance(v_cur) then
        perform erp.raise_err('ERP26','DISCOUNT_CAP_EXCEEDED',
          format('الخصم على السطر يتجاوز السقف المسموح (%s%% من قيمة السطر)', trim_scale(v_cap)),
          format('discount=%s;line_value=%s;cap_percent=%s', new.discount, new.quantity * new.unit_price, v_cap));
      end if;
    end if;
  end if;
  return new;
end $function$


CREATE OR REPLACE FUNCTION public.post_purchase_invoice(p_invoice_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  p public.purchase_invoices; it record; v_rate numeric; v_party bigint;
  v_sub numeric; v_tax numeric; v_net numeric; v_alloc numeric; v_cost numeric; v_unit numeric;
  v_inv numeric := 0; v_lines jsonb; v_jid bigint; v_date date;
begin
  select * into p from public.purchase_invoices where id = p_invoice_id for update;
  if p.id is null then perform erp.raise_err('ERP22','INVALID_STATE','فاتورة الشراء غير موجودة'); end if;
  perform erp.require_perm(array['purchasing.post']);
  perform erp.require_branch(p.branch_id);
  if p.doc_status <> 'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يمكن ترحيل فاتورة حالتها %s', p.doc_status));
  end if;
  if not exists (select 1 from public.purchase_invoice_items where purchase_invoice_id = p.id) then
    perform erp.raise_err('ERP22','INVALID_STATE','الفاتورة بلا بنود');
  end if;
  if exists (select 1 from public.purchase_invoice_items where purchase_invoice_id = p.id and discount > round(quantity * unit_cost, 4)) then
    perform erp.raise_err('ERP22','INVALID_STATE','خصم بند يتجاوز قيمته');
  end if;

  select coalesce(sum(round(quantity * unit_cost, 4) - discount), 0), coalesce(sum(tax_amount), 0)
    into v_sub, v_tax from public.purchase_invoice_items where purchase_invoice_id = p.id;
  if abs(p.subtotal - v_sub) > 0.01 or abs(p.tax - v_tax) > 0.01 then
    perform erp.raise_err('ERP22','INVALID_STATE','مجاميع الفاتورة لا تطابق بنودها', format('header_subtotal=%s;items=%s;header_tax=%s;items_tax=%s', p.subtotal, v_sub, p.tax, v_tax));
  end if;
  if p.discount > v_sub then perform erp.raise_err('ERP22','INVALID_STATE','خصم الفاتورة يتجاوز إجمالي البنود'); end if;

  v_rate := erp.resolve_rate(p.currency_id, p.exchange_rate, p.invoice_date::timestamptz);
  v_date := p.invoice_date;
  select s.party_id into v_party from public.suppliers s where s.id = p.supplier_id;
  perform erp.sys_begin();

  for it in select * from public.purchase_invoice_items where purchase_invoice_id = p.id order by id loop
    v_net := round(it.quantity * it.unit_cost, 4) - it.discount;
    v_alloc := case when v_sub > 0 then round(p.discount * v_net / v_sub, 4) else 0 end;
    v_cost := v_net - v_alloc;
    v_unit := round(v_cost / it.quantity, 4);
    perform erp.apply_purchase_cost(it.variant_id, it.quantity, round(v_unit * v_rate, 4));
    perform erp.stock_move(it.variant_id, it.warehouse_id, 'PURCHASE_IN', it.quantity, v_unit, p.currency_id,
                           'PURCHASE', p.id, it.id, now());
    update public.purchase_invoice_items set total_cost = v_net + it.tax_amount where id = it.id;
    v_inv := v_inv + v_cost;
  end loop;

  v_lines := jsonb_build_array(
    jsonb_build_object('acct', erp.gl('INVENTORY', p.branch_id), 'cur', p.currency_id, 'rate', v_rate, 'd', v_inv, 'desc', 'مشتريات مخزون'),
    jsonb_build_object('acct', erp.gl('TAX_INPUT', p.branch_id), 'cur', p.currency_id, 'rate', v_rate, 'd', p.tax, 'desc', 'ضريبة المشتريات'),
    jsonb_build_object('acct', erp.gl('AP_SUPPLIERS', p.branch_id), 'party', v_party, 'cur', p.currency_id, 'rate', v_rate, 'c', p.total_amount, 'plug', true,
                       'desc', 'ذمة مورد ' || coalesce(p.invoice_number, p.id::text))
  );
  v_jid := erp.post_journal(v_date, p.branch_id, 'فاتورة شراء ' || coalesce(p.invoice_number, p.id::text), 'PURCHASE', p.id, v_lines);

  if p.total_amount > 0 then
    perform erp.ledger_add(v_party, p.currency_id, 'PURCHASE', 0, p.total_amount, 'PURCHASE', p.id, v_date::timestamptz);
  end if;

  update public.purchase_invoices
     set exchange_rate = v_rate, total_base = round(p.total_amount * v_rate, 4),
         doc_status = 'POSTED', posted_at = now(),
         payment_status = case when p.total_amount = 0 then 'PAID' else p.payment_status end
   where id = p.id;

  return jsonb_build_object('invoice_id', p.id, 'invoice_number', p.invoice_number, 'total_amount', p.total_amount,
    'total_base', round(p.total_amount * v_rate, 4), 'inventory_value', v_inv, 'journal_id', v_jid);
end $function$


CREATE OR REPLACE FUNCTION public.refresh_draft_line_prices(p_sale_id bigint, p_line_ids bigint[] DEFAULT NULL::bigint[])
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  s public.sales; it record; v_new numeric; v_rate numeric; v_unit numeric;
  v_updated int := 0; v_unchanged int := 0; v_failed jsonb := '[]'::jsonb;
begin
  select * into s from public.sales sa where sa.id = p_sale_id for update;
  if s.id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','فاتورة البيع غير موجودة');
  end if;
  perform erp.require_perm(array['sales.create']);
  perform erp.require_branch(s.branch_id);
  if s.doc_status <> 'DRAFT' then
    perform erp.raise_err('ERP03','DOC_ITEMS_LOCKED','لا يمكن تحديث أسعار فاتورة ليست مسودة');
  end if;
  if s.price_list_id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','الفاتورة بلا قائمة أسعار');
  end if;

  for it in
    select i.* from public.sale_items i
     where i.sale_id = s.id and (p_line_ids is null or i.id = any(p_line_ids))
     order by i.id
  loop
    begin
      select r.amount into v_new
        from public.resolve_price(it.variant_id, s.price_list_id, it.list_price_currency_id, now()) r;
      if v_new is null then
        v_failed := v_failed || jsonb_build_object('line_id', it.id, 'reason', 'NOT_FOUND');
        continue;
      end if;
      if abs(v_new - it.list_price) <= erp.rounding_tolerance(it.list_price_currency_id) then
        v_unchanged := v_unchanged + 1;
        continue;
      end if;
      if it.list_price_currency_id = s.currency_id then
        v_rate := null; v_unit := v_new;
      else
        v_rate := erp.resolve_rate(it.list_price_currency_id, null, now()) / erp.resolve_rate(s.currency_id, null, now());
        v_unit := erp.round_currency(v_new * v_rate, s.currency_id);
      end if;
      update public.sale_items
         set list_price = v_new, price_exchange_rate = v_rate, unit_price = v_unit
       where id = it.id;
      v_updated := v_updated + 1;
    exception when others then
      v_failed := v_failed || jsonb_build_object('line_id', it.id, 'reason', sqlerrm);
    end;
  end loop;

  return jsonb_build_object('sale_id', s.id, 'updated', v_updated, 'unchanged', v_unchanged, 'failed', v_failed);
end $function$


CREATE OR REPLACE FUNCTION public.save_purchase_invoice_draft(p_invoice_id bigint, p_header jsonb, p_items jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
  v_old public.purchase_invoices;
  v_id bigint;
  v_supplier bigint; v_branch bigint; v_cur bigint; v_rate numeric; v_date date; v_due date;
  v_number text; v_notes text; v_disc numeric;
  v_sub numeric := 0; v_tax numeric := 0; v_total numeric;
  it jsonb;
  v_item_id bigint; v_var bigint; v_wh bigint; v_qty numeric; v_cost numeric; v_ld numeric;
  v_taxrate bigint; v_tax_amt numeric; v_gross numeric; v_net numeric; v_inotes text;
  v_ids bigint[] := '{}'; v_n int := 0; w public.warehouses;
begin
  perform erp.require_perm(array['purchasing.create','purchasing.post']);

  if p_header is null or jsonb_typeof(p_header) <> 'object' then
    perform erp.raise_err('ERP22','INVALID_STATE','رأس الفاتورة غير صالح');
  end if;
  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    perform erp.raise_err('ERP22','INVALID_STATE','الفاتورة بلا بنود');
  end if;
  -- Server-owned fields must never be sent by a client.
  if p_header ?| array['subtotal','tax','total_amount','total_base','doc_status','payment_status','posted_at'] then
    perform erp.raise_err('ERP22','INVALID_STATE','حقول المجاميع والحالة تحسبها الخادم ولا تُرسل من العميل');
  end if;
  if exists (select 1 from jsonb_array_elements(p_items) e where e ?| array['total_cost','purchase_invoice_id']) then
    perform erp.raise_err('ERP22','INVALID_STATE','إجمالي البند يحسبه الخادم ولا يُرسل من العميل');
  end if;

  v_supplier := (p_header ->> 'supplier_id')::bigint;
  v_branch   := (p_header ->> 'branch_id')::bigint;
  v_cur      := (p_header ->> 'currency_id')::bigint;
  v_rate     := coalesce((p_header ->> 'exchange_rate')::numeric, 1);
  v_date     := (p_header ->> 'invoice_date')::date;
  v_due      := (p_header ->> 'due_date')::date;
  v_number   := nullif(btrim(p_header ->> 'invoice_number'), '');
  v_notes    := nullif(btrim(p_header ->> 'notes'), '');
  v_disc     := coalesce((p_header ->> 'discount')::numeric, 0);

  if v_supplier is null or v_branch is null or v_cur is null or v_date is null then
    perform erp.raise_err('ERP22','INVALID_STATE','المورد والفرع والعملة وتاريخ الفاتورة مطلوبة');
  end if;
  if v_rate <= 0 then perform erp.raise_err('ERP22','INVALID_STATE','سعر الصرف يجب أن يكون موجباً'); end if;
  if v_disc < 0 then perform erp.raise_err('ERP22','INVALID_STATE','خصم الفاتورة لا يكون سالباً'); end if;
  if v_due is not null and v_due < v_date then perform erp.raise_err('ERP22','INVALID_STATE','تاريخ الاستحقاق قبل تاريخ الفاتورة'); end if;
  if not exists (select 1 from public.suppliers s where s.id = v_supplier and s.is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE','المورد غير موجود أو غير فعّال');
  end if;
  if not exists (select 1 from public.currencies c where c.id = v_cur) then
    perform erp.raise_err('ERP22','INVALID_STATE','العملة غير موجودة');
  end if;

  if p_invoice_id is not null then
    select * into v_old from public.purchase_invoices where id = p_invoice_id for update;
    if v_old.id is null then perform erp.raise_err('ERP22','INVALID_STATE','فاتورة الشراء غير موجودة'); end if;
    if v_old.doc_status <> 'DRAFT' then
      perform erp.raise_err('ERP03','DOC_ITEMS_LOCKED', format('لا يمكن تعديل فاتورة حالتها %s', v_old.doc_status));
    end if;
    perform erp.require_branch(v_old.branch_id);
  end if;
  perform erp.require_branch(v_branch);

  -- Pass 1: validate every line and compute totals (no writes yet).
  for it in select e from jsonb_array_elements(p_items) e loop
    v_item_id := (it ->> 'id')::bigint;
    v_var := (it ->> 'variant_id')::bigint;
    v_wh  := (it ->> 'warehouse_id')::bigint;
    v_qty := (it ->> 'quantity')::numeric;
    v_cost := (it ->> 'unit_cost')::numeric;
    v_ld := coalesce((it ->> 'discount')::numeric, 0);
    v_taxrate := (it ->> 'tax_rate_id')::bigint;
    v_tax_amt := round(coalesce((it ->> 'tax_amount')::numeric, 0), 4);

    if v_var is null or not exists (select 1 from public.product_variants pv where pv.id = v_var and pv.is_active) then
      perform erp.raise_err('ERP22','INVALID_STATE','صنف غير موجود أو غير فعّال', format('variant_id=%s', coalesce(v_var::text,'null')));
    end if;
    select * into w from public.warehouses x where x.id = v_wh;
    if w.id is null or not w.is_active then
      perform erp.raise_err('ERP22','INVALID_STATE','المستودع غير موجود أو غير فعّال', format('warehouse_id=%s', coalesce(v_wh::text,'null')));
    end if;
    if w.branch_id is not null and w.branch_id <> v_branch then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','المستودع لا يتبع فرع الفاتورة', format('warehouse_id=%s;branch_id=%s', w.id, v_branch));
    end if;
    if v_qty is null or v_qty <= 0 then perform erp.raise_err('ERP22','INVALID_STATE','الكمية يجب أن تكون أكبر من صفر'); end if;
    if v_cost is null or v_cost <= 0 then perform erp.raise_err('ERP22','INVALID_STATE','تكلفة الوحدة يجب أن تكون أكبر من صفر'); end if;
    v_gross := round(v_qty * v_cost, 4);
    if v_ld < 0 or v_ld > v_gross then perform erp.raise_err('ERP22','INVALID_STATE','خصم البند غير صالح أو يتجاوز قيمته'); end if;
    if v_tax_amt < 0 then perform erp.raise_err('ERP22','INVALID_STATE','ضريبة البند لا تكون سالبة'); end if;
    if v_taxrate is not null and not exists (select 1 from public.tax_rates t where t.id = v_taxrate and t.is_active) then
      perform erp.raise_err('ERP22','INVALID_STATE','معدل الضريبة غير موجود أو غير فعّال');
    end if;
    if v_item_id is not null then
      if v_item_id = any(v_ids) then perform erp.raise_err('ERP22','INVALID_STATE','بند مكرر في الطلب'); end if;
      if p_invoice_id is null or not exists (select 1 from public.purchase_invoice_items i where i.id = v_item_id and i.purchase_invoice_id = p_invoice_id) then
        perform erp.raise_err('ERP22','INVALID_STATE','بند لا يتبع هذه الفاتورة', format('item_id=%s', v_item_id));
      end if;
      v_ids := v_ids || v_item_id;
    end if;
    v_sub := v_sub + (v_gross - v_ld);
    v_tax := v_tax + v_tax_amt;
  end loop;

  if v_disc > v_sub then perform erp.raise_err('ERP22','INVALID_STATE','خصم الفاتورة يتجاوز إجمالي البنود'); end if;
  v_total := v_sub - v_disc + v_tax;

  -- Writes (single transaction: all or nothing).
  if p_invoice_id is null then
    insert into public.purchase_invoices(supplier_id, branch_id, currency_id, exchange_rate, invoice_number, invoice_date, due_date,
                                         subtotal, discount, tax, total_amount, notes)
    values (v_supplier, v_branch, v_cur, v_rate, v_number, v_date, v_due, v_sub, v_disc, v_tax, v_total, v_notes)
    returning id into v_id;
  else
    v_id := p_invoice_id;
    update public.purchase_invoices
       set supplier_id = v_supplier, branch_id = v_branch, currency_id = v_cur, exchange_rate = v_rate,
           invoice_number = v_number, invoice_date = v_date, due_date = v_due,
           subtotal = v_sub, discount = v_disc, tax = v_tax, total_amount = v_total, notes = v_notes
     where id = v_id;
  end if;

  for it in select e from jsonb_array_elements(p_items) e loop
    v_item_id := (it ->> 'id')::bigint;
    v_qty := (it ->> 'quantity')::numeric;
    v_cost := (it ->> 'unit_cost')::numeric;
    v_ld := coalesce((it ->> 'discount')::numeric, 0);
    v_tax_amt := round(coalesce((it ->> 'tax_amount')::numeric, 0), 4);
    v_net := round(v_qty * v_cost, 4) - v_ld;
    v_inotes := nullif(btrim(it ->> 'notes'), '');
    if v_item_id is not null then
      update public.purchase_invoice_items
         set variant_id = (it ->> 'variant_id')::bigint, warehouse_id = (it ->> 'warehouse_id')::bigint,
             quantity = v_qty, unit_cost = v_cost, discount = v_ld,
             tax_rate_id = (it ->> 'tax_rate_id')::bigint, tax_amount = v_tax_amt,
             total_cost = v_net + v_tax_amt, notes = v_inotes
       where id = v_item_id and purchase_invoice_id = v_id;
    else
      insert into public.purchase_invoice_items(purchase_invoice_id, variant_id, warehouse_id, quantity, unit_cost, discount,
                                                tax_rate_id, tax_amount, total_cost, notes)
      values (v_id, (it ->> 'variant_id')::bigint, (it ->> 'warehouse_id')::bigint, v_qty, v_cost, v_ld,
              (it ->> 'tax_rate_id')::bigint, v_tax_amt, v_net + v_tax_amt, v_inotes)
      returning id into v_item_id;
    end if;
    v_ids := v_ids || v_item_id;
    v_n := v_n + 1;
  end loop;

  if p_invoice_id is not null then
    delete from public.purchase_invoice_items where purchase_invoice_id = v_id and id <> all(v_ids);
  end if;

  return jsonb_build_object('invoice_id', v_id, 'subtotal', v_sub, 'discount', v_disc, 'tax', v_tax,
                            'total_amount', v_total, 'items', v_n);
exception
  when invalid_text_representation or numeric_value_out_of_range or datetime_field_overflow
       or invalid_datetime_format or null_value_not_allowed then
    perform erp.raise_err('ERP22','INVALID_STATE','بيانات الفاتورة غير صالحة (نوع أو قيمة غير صحيحة)', sqlerrm);
    return null;
end $function$


CREATE TRIGGER trg_actor BEFORE INSERT ON public.exchange_rates FOR EACH ROW EXECUTE FUNCTION erp.set_created_by();
CREATE TRIGGER trg_audit_rate AFTER INSERT OR UPDATE ON public.exchange_rates FOR EACH ROW EXECUTE FUNCTION erp.audit_rate_change();
CREATE TRIGGER trg_fx_guard BEFORE DELETE OR UPDATE ON public.exchange_rates FOR EACH ROW EXECUTE FUNCTION erp.exchange_rate_guard();
CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.exchange_rates FOR EACH ROW EXECUTE FUNCTION erp.set_updated_at();
CREATE TRIGGER trg_actor BEFORE INSERT ON public.expenses FOR EACH ROW EXECUTE FUNCTION erp.set_created_by();
CREATE TRIGGER trg_audit AFTER INSERT OR DELETE OR UPDATE ON public.expenses FOR EACH ROW EXECUTE FUNCTION erp.audit_row();
CREATE TRIGGER trg_forbid_direct_post BEFORE INSERT OR UPDATE ON public.expenses FOR EACH ROW EXECUTE FUNCTION erp.forbid_direct_post('status', 'reversal_of_id');
CREATE TRIGGER trg_guard_ccy BEFORE INSERT OR UPDATE ON public.expenses FOR EACH ROW EXECUTE FUNCTION erp.account_currency_guard();
CREATE TRIGGER trg_guard_perm BEFORE INSERT OR UPDATE ON public.expenses FOR EACH ROW EXECUTE FUNCTION erp.guard_status_permission('status', 'finance.expenses', 'finance.manage');
CREATE TRIGGER trg_protect_posted BEFORE DELETE OR UPDATE ON public.expenses FOR EACH ROW EXECUTE FUNCTION erp.protect_posted_doc('status', 'reviewed_by,reviewed_at,review_note,receipt_image_path');
CREATE TRIGGER trg_receipt_guard BEFORE UPDATE OF receipt_image_path ON public.expenses FOR EACH ROW EXECUTE FUNCTION erp.expense_receipt_guard();
CREATE TRIGGER trg_review_guard BEFORE INSERT OR UPDATE ON public.expenses FOR EACH ROW EXECUTE FUNCTION erp.expense_review_guard();
CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.expenses FOR EACH ROW EXECUTE FUNCTION erp.set_updated_at();
CREATE TRIGGER trg_actor BEFORE INSERT ON public.money_transfers FOR EACH ROW EXECUTE FUNCTION erp.set_created_by();
CREATE TRIGGER trg_audit AFTER INSERT OR DELETE OR UPDATE ON public.money_transfers FOR EACH ROW EXECUTE FUNCTION erp.audit_row();
CREATE TRIGGER trg_forbid_direct_post BEFORE INSERT OR UPDATE ON public.money_transfers FOR EACH ROW EXECUTE FUNCTION erp.forbid_direct_post('status', 'reversal_of_id');
CREATE TRIGGER trg_guard BEFORE INSERT OR UPDATE ON public.money_transfers FOR EACH ROW EXECUTE FUNCTION erp.money_transfer_guard();
CREATE TRIGGER trg_guard_perm BEFORE INSERT OR UPDATE ON public.money_transfers FOR EACH ROW EXECUTE FUNCTION erp.guard_status_permission('status', 'finance.manage');
CREATE TRIGGER trg_protect_posted BEFORE DELETE OR UPDATE ON public.money_transfers FOR EACH ROW EXECUTE FUNCTION erp.protect_posted_doc('status');
CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.money_transfers FOR EACH ROW EXECUTE FUNCTION erp.set_updated_at();
CREATE TRIGGER trg_audit AFTER INSERT OR DELETE OR UPDATE ON public.payment_allocations FOR EACH ROW EXECUTE FUNCTION erp.audit_row();
CREATE TRIGGER trg_guard BEFORE INSERT OR UPDATE ON public.payment_allocations FOR EACH ROW EXECUTE FUNCTION erp.payment_allocation_guard();
CREATE TRIGGER trg_protect_items BEFORE INSERT OR DELETE OR UPDATE ON public.payment_allocations FOR EACH ROW EXECUTE FUNCTION erp.protect_posted_children('payments', 'payment_id', 'status', 'Y');
CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.payment_allocations FOR EACH ROW EXECUTE FUNCTION erp.set_updated_at();
CREATE TRIGGER trg_guard BEFORE INSERT OR UPDATE ON public.payment_lines FOR EACH ROW EXECUTE FUNCTION erp.payment_line_guard();
CREATE TRIGGER trg_guard_ccy BEFORE INSERT OR UPDATE ON public.payment_lines FOR EACH ROW EXECUTE FUNCTION erp.account_currency_guard();
CREATE TRIGGER trg_protect_items BEFORE INSERT OR DELETE OR UPDATE ON public.payment_lines FOR EACH ROW EXECUTE FUNCTION erp.protect_posted_children('payments', 'payment_id', 'status', 'Y');
CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.payment_lines FOR EACH ROW EXECUTE FUNCTION erp.set_updated_at();
CREATE TRIGGER trg_actor BEFORE INSERT ON public.purchase_invoices FOR EACH ROW EXECUTE FUNCTION erp.set_created_by();
CREATE TRIGGER trg_audit AFTER INSERT OR DELETE OR UPDATE ON public.purchase_invoices FOR EACH ROW EXECUTE FUNCTION erp.audit_row();
CREATE TRIGGER trg_b71_status_context BEFORE INSERT OR UPDATE OF doc_status ON public.purchase_invoices FOR EACH ROW EXECUTE FUNCTION erp.b71_guard_document_status('doc_status');
CREATE TRIGGER trg_guard_perm BEFORE INSERT OR UPDATE ON public.purchase_invoices FOR EACH ROW EXECUTE FUNCTION erp.guard_status_permission('doc_status', 'purchasing.post', 'purchasing.return');
CREATE TRIGGER trg_protect_posted BEFORE DELETE OR UPDATE ON public.purchase_invoices FOR EACH ROW EXECUTE FUNCTION erp.protect_posted_doc('doc_status', 'payment_status');
CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.purchase_invoices FOR EACH ROW EXECUTE FUNCTION erp.set_updated_at();
CREATE TRIGGER trg_guard BEFORE INSERT OR UPDATE ON public.sale_items FOR EACH ROW EXECUTE FUNCTION erp.sale_item_guard();
CREATE TRIGGER trg_protect_items BEFORE INSERT OR DELETE OR UPDATE ON public.sale_items FOR EACH ROW EXECUTE FUNCTION erp.protect_posted_children('sales', 'sale_id', 'doc_status');
CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.sale_items FOR EACH ROW EXECUTE FUNCTION erp.set_updated_at();
CREATE TRIGGER trg_actor BEFORE INSERT ON public.sales FOR EACH ROW EXECUTE FUNCTION erp.set_created_by();
CREATE TRIGGER trg_assign_code BEFORE INSERT ON public.sales FOR EACH ROW EXECUTE FUNCTION erp.assign_invoice_code();
CREATE TRIGGER trg_assign_number BEFORE INSERT ON public.sales FOR EACH ROW EXECUTE FUNCTION erp.assign_doc_number('invoice_number', 'SALE');
CREATE TRIGGER trg_audit AFTER INSERT OR DELETE OR UPDATE ON public.sales FOR EACH ROW EXECUTE FUNCTION erp.audit_row();
CREATE TRIGGER trg_guard_perm BEFORE INSERT OR UPDATE ON public.sales FOR EACH ROW EXECUTE FUNCTION erp.guard_status_permission('doc_status', 'sales.post', 'sales.return');
CREATE TRIGGER trg_protect_posted BEFORE DELETE OR UPDATE ON public.sales FOR EACH ROW EXECUTE FUNCTION erp.protect_posted_doc('doc_status', 'payment_status');
CREATE TRIGGER trg_sale_guard BEFORE INSERT OR UPDATE ON public.sales FOR EACH ROW EXECUTE FUNCTION erp.sale_header_guard();
CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.sales FOR EACH ROW EXECUTE FUNCTION erp.set_updated_at();

grant execute on function erp.post_journal(date,bigint,text,text,bigint,jsonb,bigint) to public;
notify pgrst,'reload schema';
commit;
