-- No silent destruction of refund identities; abort if active mappings exist.
do $$ begin if exists(select 1 from erp.purchase_return_refund_drafts) then raise exception 'PUR04 refund mappings exist; reconcile before rollback'; end if; end $$;
CREATE OR REPLACE FUNCTION public.post_purchase_return(p_return_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  r public.purchase_returns; p public.purchase_invoices; ri record; v_rate numeric; v_party bigint;
  v_already numeric; v_line numeric; v_tax numeric; v_cost numeric := 0; v_taxsum numeric := 0; v_total numeric;
  v_ref numeric; v_pay public.payments; v_lines jsonb; v_jid bigint;
begin
  select * into r from public.purchase_returns where id = p_return_id for update;
  if r.id is null then perform erp.raise_err('ERP22','INVALID_STATE','مرتجع الشراء غير موجود'); end if;
  perform erp.require_perm(array['purchasing.return']);
  perform erp.require_branch(r.branch_id);
  perform erp.require_warehouse(r.warehouse_id);
  if r.status <> 'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يمكن ترحيل مرتجع حالته %s', r.status));
  end if;
  select * into p from public.purchase_invoices where id = r.purchase_invoice_id;
  if p.doc_status <> 'POSTED' then perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','فاتورة الشراء الأصلية غير مُرحَّلة'); end if;
  if not exists (select 1 from public.purchase_return_items where purchase_return_id = r.id) then
    perform erp.raise_err('ERP22','INVALID_STATE','المرتجع بلا بنود');
  end if;
  v_rate := p.exchange_rate;
  select s.party_id into v_party from public.suppliers s where s.id = p.supplier_id;
  perform erp.sys_begin();

  for ri in
    select x.*, pii.quantity as orig_qty, pii.tax_amount as orig_tax
      from public.purchase_return_items x join public.purchase_invoice_items pii on pii.id = x.purchase_invoice_item_id
     where x.purchase_return_id = r.id order by x.id
  loop
    select coalesce(sum(y.quantity), 0) into v_already
      from public.purchase_return_items y join public.purchase_returns r2 on r2.id = y.purchase_return_id
     where y.purchase_invoice_item_id = ri.purchase_invoice_item_id and r2.status = 'POSTED';
    if v_already + ri.quantity > ri.orig_qty then
      perform erp.raise_err('ERP22','INVALID_STATE','كمية المرتجع تتجاوز الكمية المشتراة غير المرتجعة',
        format('item_id=%s;bought=%s;returned=%s;requested=%s', ri.purchase_invoice_item_id, ri.orig_qty, v_already, ri.quantity));
    end if;
    v_line := round(ri.quantity * ri.unit_cost, 4);
    v_tax := round(ri.orig_tax * ri.quantity / ri.orig_qty, 4);
    update public.purchase_return_items set total_cost = v_line where id = ri.id;
    perform erp.stock_move(ri.variant_id, r.warehouse_id, 'PURCHASE_RETURN', ri.quantity, ri.unit_cost, r.currency_id,
                           'PURCHASE_RETURN', r.id, ri.id, r.return_date);
    v_cost := v_cost + v_line; v_taxsum := v_taxsum + v_tax;
  end loop;
  v_total := v_cost + v_taxsum;

  if r.settlement_method = 'CASH_REFUND' then
    select * into v_pay from public.payments where id = r.refund_payment_id;
    if v_pay.id is null or v_pay.status <> 'POSTED' or v_pay.payment_type <> 'REFUND' then
      perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','الاسترداد النقدي يتطلب دفعة REFUND مُرحَّلة');
    end if;
    select coalesce(sum(a.settled_amount), 0) into v_ref from public.payment_allocations a
     where a.payment_id = v_pay.id and a.purchase_return_id = r.id and a.allocation_type = 'REFUND';
    if abs(v_ref - v_total) > erp.rounding_tolerance(r.currency_id) then
      perform erp.raise_err('ERP22','INVALID_STATE','مجموع تخصيصات الاسترداد لا يساوي إجمالي المرتجع', format('allocated=%s;total=%s', v_ref, v_total));
    end if;
  end if;

  v_lines := jsonb_build_array(
    jsonb_build_object('acct', erp.gl('AP_SUPPLIERS', r.branch_id), 'party', v_party, 'cur', r.currency_id, 'rate', v_rate, 'd', v_total, 'plug', true, 'desc', 'تخفيض ذمة المورد'),
    jsonb_build_object('acct', erp.gl('INVENTORY', r.branch_id), 'cur', r.currency_id, 'rate', v_rate, 'c', v_cost, 'desc', 'إخراج مخزون مرتجع'),
    jsonb_build_object('acct', erp.gl('TAX_INPUT', r.branch_id), 'cur', r.currency_id, 'rate', v_rate, 'c', v_taxsum, 'desc', 'عكس ضريبة المشتريات')
  );
  v_jid := erp.post_journal(erp.local_date(r.return_date), r.branch_id, 'مرتجع شراء ' || r.return_number, 'PURCHASE_RETURN', r.id, v_lines);

  if v_total > 0 then
    perform erp.ledger_add(v_party, r.currency_id, 'PURCHASE_RETURN', v_total, 0, 'PURCHASE_RETURN', r.id, r.return_date);
  end if;
  update public.purchase_returns set subtotal = v_total, total_base = round(v_total * v_rate, 4), status = 'POSTED', posted_at = now() where id = r.id;
  perform erp.refresh_payment_status('PURCHASE', r.purchase_invoice_id);

  return jsonb_build_object('return_id', r.id, 'return_number', r.return_number, 'total_credit', v_total,
    'total_base', round(v_total * v_rate, 4), 'journal_id', v_jid);
end $function$;

CREATE OR REPLACE FUNCTION public.save_purchase_return_draft(p_return_id bigint, p_header jsonb, p_items jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
  v_return public.purchase_returns;
  v_invoice public.purchase_invoices;
  v_line record;
  v_warehouse public.warehouses;
  v_request uuid := (p_header->>'request_id')::uuid;
  v_invoice_id bigint := (p_header->>'purchase_invoice_id')::bigint;
  v_warehouse_id bigint := (p_header->>'warehouse_id')::bigint;
  v_version timestamptz := (p_header->>'updated_at')::timestamptz;
  v_date timestamptz := (p_header->>'return_date')::timestamptz;
  v_payment bigint := (p_header->>'refund_payment_id')::bigint;
  v_reason text := nullif(btrim(p_header->>'return_reason'), '');
  v_method text := p_header->>'settlement_method';
  v_item jsonb;
  v_quantity numeric;
  v_posted numeric;
  v_total numeric := 0;
begin
  perform erp.require_perm(array['purchasing.return']);
  perform erp.require_perm(array['costs.view']);
  if jsonb_typeof(p_header) is distinct from 'object'
    or jsonb_typeof(p_items) is distinct from 'array'
    or exists (select 1 from jsonb_object_keys(p_header) as h(key)
      where key not in ('request_id','purchase_invoice_id','warehouse_id',
        'return_date','return_reason','settlement_method','notes','updated_at','refund_payment_id','check_refund_service'))
  then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid return draft payload');
  end if;

  if p_return_id is not null then
    select * into v_return from public.purchase_returns where id=p_return_id for update;
    if not found then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','Return inaccessible');
    end if;
    perform erp.require_branch(v_return.branch_id);
    perform erp.require_warehouse(v_return.warehouse_id);
    if v_return.status <> 'DRAFT' then
      perform erp.raise_err('ERP03','DOC_ITEMS_LOCKED','Return is locked');
    end if;
    if p_header ? 'check_refund_service' then
      if p_header <> jsonb_build_object('check_refund_service', true, 'updated_at', p_header->>'updated_at')
        or p_items <> '[]'::jsonb
        or v_return.settlement_method <> 'CASH_REFUND'
        or v_return.updated_at is distinct from v_version
      then
        perform erp.raise_err('ERP22','INVALID_STATE','Invalid refund service check');
      end if;
      return jsonb_build_object('id',v_return.id);
    end if;
    if v_payment is not null then
      if p_header <> jsonb_build_object('refund_payment_id', v_payment)
        or p_items <> '[]'::jsonb
        or v_return.settlement_method <> 'CASH_REFUND'
        or (v_return.refund_payment_id is not null and v_return.refund_payment_id <> v_payment)
      then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Invalid refund link');
      end if;
      select coalesce(sum(round(i.quantity * c.unit_cost,4)
        + round(coalesce(l.tax_amount,0) * i.quantity / l.quantity,4)),0)
        into v_total
        from public.purchase_return_items i
        join public.purchase_invoice_items l on l.id=i.purchase_invoice_item_id
        join public.v_purchase_items_costs c on c.id=l.id
        where i.purchase_return_id=v_return.id;
      if v_total <= 0 or not exists (
        select 1 from public.payment_allocations a
        join public.payments p on p.id=a.payment_id
        join public.payment_lines l on l.id=a.payment_line_id and l.payment_id=p.id
        join public.suppliers s on s.id=v_return.supplier_id
        where a.purchase_return_id=v_return.id and p.id=v_payment
          and p.status='POSTED' and p.payment_type='REFUND' and p.reversal_of_payment_id is null
          and l.line_type='SUPPLIER_REFUND' and l.direction='IN'
          and p.branch_id=v_return.branch_id and p.party_id=s.party_id
          and a.allocation_type='REFUND' and a.debt_currency_id=v_return.currency_id
        group by p.id having sum(a.settled_amount)=v_total
      ) then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Posted supplier refund allocation required');
      end if;
      if v_return.refund_payment_id is null then
        update public.purchase_returns set refund_payment_id=v_payment
          where id=v_return.id returning * into v_return;
      end if;
      return jsonb_build_object('id',v_return.id,'return_number',v_return.return_number,
        'updated_at',v_return.updated_at);
    end if;
    if v_return.refund_payment_id is not null or exists (
      select 1 from public.payment_allocations a join public.payments p on p.id=a.payment_id
      where a.purchase_return_id=v_return.id and a.allocation_type='REFUND'
        and p.status in ('DRAFT','POSTED')
    ) then
      perform erp.raise_err('ERP03','DOC_ITEMS_LOCKED','A refund voucher already exists');
    end if;
    if v_return.updated_at is distinct from v_version then
      perform erp.raise_err('ERP22','INVALID_STATE','PURCHASE_RETURN_VERSION_CONFLICT');
    end if;
  elsif v_request is null or v_payment is not null or v_version is not null or p_header ? 'check_refund_service' then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid return request identity');
  end if;

  select * into v_invoice from public.purchase_invoices where id=v_invoice_id;
  if not found or v_invoice.doc_status <> 'POSTED' then
    perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','A posted purchase invoice is required');
  end if;
  perform erp.require_branch(v_invoice.branch_id);
  perform erp.require_warehouse(v_warehouse_id);
  select * into v_warehouse from public.warehouses where id=v_warehouse_id and is_active;
  if not found or (v_warehouse.branch_id is not null and v_warehouse.branch_id <> v_invoice.branch_id) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Warehouse outside invoice branch');
  end if;

  if p_return_id is null then
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_request::text,61));
    select * into v_return from public.purchase_returns where draft_request_id=v_request;
    if found then
      perform erp.require_branch(v_return.branch_id);
      perform erp.require_warehouse(v_return.warehouse_id);
      if v_return.created_by is distinct from auth.uid() or v_return.status <> 'DRAFT' then
        perform erp.raise_err('ERP22','INVALID_STATE','PURCHASE_RETURN_VERSION_CONFLICT');
      end if;
      return jsonb_build_object('id',v_return.id,'return_number',v_return.return_number,
        'updated_at',v_return.updated_at);
    end if;
  end if;
  if v_date is null or v_reason is null or char_length(v_reason)>250
    or v_method is null or v_method not in ('SUPPLIER_CREDIT','CASH_REFUND')
    or jsonb_array_length(p_items)=0
    or exists (select 1 from jsonb_array_elements(p_items) i
      group by (i->>'purchase_invoice_item_id')::bigint having count(*)>1)
  then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid return header or duplicate lines');
  end if;
  for v_item in select value from jsonb_array_elements(p_items) loop
    select id, quantity into v_line from public.purchase_invoice_items
      where id=(v_item->>'purchase_invoice_item_id')::bigint and purchase_invoice_id=v_invoice.id;
    v_quantity := (v_item->>'quantity')::numeric;
    if not found or v_item - 'purchase_invoice_item_id' - 'quantity' <> '{}'::jsonb
      or v_quantity is null or v_quantity <= 0 or v_quantity <> round(v_quantity,4)
      or v_quantity::text in ('NaN','Infinity','-Infinity')
    then
      perform erp.raise_err('ERP22','INVALID_STATE','Invalid return line');
    end if;
    select coalesce(sum(i.quantity),0) into v_posted from public.purchase_return_items i
      join public.purchase_returns r on r.id=i.purchase_return_id
      where i.purchase_invoice_item_id=v_line.id and r.status='POSTED';
    if v_quantity > v_line.quantity - v_posted then
      perform erp.raise_err('ERP22','INVALID_STATE','Quantity exceeds returnable quantity');
    end if;
  end loop;
  if p_return_id is null then
    insert into public.purchase_returns(draft_request_id,purchase_invoice_id,supplier_id,
      branch_id,warehouse_id,currency_id,return_date,return_reason,settlement_method,notes)
    values(v_request,v_invoice.id,v_invoice.supplier_id,v_invoice.branch_id,v_warehouse_id,
      v_invoice.currency_id,v_date,v_reason,v_method,nullif(btrim(p_header->>'notes'),''))
    returning * into v_return;
  else
    if v_return.purchase_invoice_id <> v_invoice.id then
      perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Original invoice is fixed after creation');
    end if;
    update public.purchase_returns set warehouse_id=v_warehouse_id,return_date=v_date,
      return_reason=v_reason,settlement_method=v_method,notes=nullif(btrim(p_header->>'notes'),'')
      where id=v_return.id returning * into v_return;
    delete from public.purchase_return_items where purchase_return_id=v_return.id;
  end if;
  insert into public.purchase_return_items(purchase_return_id,purchase_invoice_item_id,
    variant_id,quantity,unit_cost,total_cost)
  select v_return.id,c.id,c.variant_id,(i->>'quantity')::numeric,c.unit_cost,
    round((i->>'quantity')::numeric*c.unit_cost,4)
  from jsonb_array_elements(p_items) i
  join public.v_purchase_items_costs c on c.id=(i->>'purchase_invoice_item_id')::bigint;
  return jsonb_build_object('id',v_return.id,'return_number',v_return.return_number,
    'updated_at',v_return.updated_at);
exception
  when invalid_text_representation or numeric_value_out_of_range
    or datetime_field_overflow or invalid_datetime_format or null_value_not_allowed then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid return data');
    return null;
end
$function$;

CREATE OR REPLACE FUNCTION erp.post_payment_core(p_payment_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  pay public.payments; ln record; al record; rs public.payment_reasons;
  v_par record; v_rem record;
  v_base bigint:=erp.base_currency_id(); v_date date; v_exp text; v_pdir text;
  v_rate numeric; v_amt_base numeric; v_lines jsonb:='[]'::jsonb;
  v_net_in numeric:=0; v_alloc_sum numeric:=0; v_nlines int:=0; v_nalloc int:=0;
  v_party bigint; v_docrate numeric; v_doc_cur bigint; v_doc_party bigint;
  v_doc_status text; v_doc_kind text; v_acct bigint;
  v_line_rate numeric; v_credit boolean; v_dbase numeric; v_plugged boolean:=false;
  v_used numeric; v_dr numeric; v_cr numeric; v_diff numeric; v_jid bigint;
  v_ref_total numeric; v_ret_total numeric; v_tol_d numeric;
  v_cross_rate numeric; v_expected_settled numeric;
begin
  select * into pay from public.payments where id=p_payment_id for update;
  if pay.id is null then perform erp.raise_err('ERP22','INVALID_STATE','الدفعة غير موجودة'); end if;
  perform erp.require_perm(array['finance.payments']);
  perform erp.require_branch(pay.branch_id);
  if pay.status<>'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION',format('لا يمكن ترحيل دفعة حالتها %s',pay.status));
  end if;
  perform erp.pos_lock_payment_sales(pay.id);
  perform erp.assert_session_open(pay.pos_session_id);
  v_date:=erp.local_date(pay.payment_date);
  perform erp.sys_begin();

  if pay.payment_type in ('EMPLOYEE_PAYMENT','OWNER_WITHDRAWAL','OWNER_CONTRIBUTION') then
    select * into rs from public.payment_reasons where id=pay.reason_id;
    if rs.id is null or rs.gl_account_id is null then
      perform erp.raise_err('ERP17','REASON_MISMATCH',
        'هذا النوع من الدفعات يتطلب سبباً مرتبطاً بحساب محاسبي');
    end if;
    if exists(select 1 from public.payment_allocations where payment_id=pay.id) then
      perform erp.raise_err('ERP22','INVALID_STATE','لا تُخصَّص هذه الدفعة على مستندات');
    end if;
  end if;
  if not exists(select 1 from public.payment_lines where payment_id=pay.id)
    and not exists(select 1 from public.payment_allocations
      where payment_id=pay.id and allocation_type='ADVANCE_APPLICATION') then
    perform erp.raise_err('ERP22','INVALID_STATE','الدفعة بلا أسطر نقدية');
  end if;

  for ln in
    select l.*,f.gl_account_id as f_gl,f.is_active as f_active
    from public.payment_lines l join public.financial_accounts f on f.id=l.financial_account_id
    where l.payment_id=pay.id order by l.id
  loop
    v_nlines:=v_nlines+1;
    if ln.line_type='CHANGE_GIVEN' then
      select direction into v_pdir from public.payment_lines where id=ln.parent_line_id;
      if ln.direction=v_pdir then
        perform erp.raise_err('ERP22','INVALID_STATE',
          'اتجاه سطر الباقي يجب أن يعاكس اتجاه السطر الأصل','line_id='||ln.id);
      end if;
    else
      v_exp:=case pay.payment_type
        when 'CUSTOMER_RECEIPT' then 'IN'
        when 'SUPPLIER_PAYMENT' then 'OUT'
        when 'EMPLOYEE_PAYMENT' then 'OUT'
        when 'OWNER_WITHDRAWAL' then 'OUT'
        when 'OWNER_CONTRIBUTION' then 'IN'
        when 'REFUND' then case ln.line_type
          when 'CUSTOMER_REFUND' then 'OUT'
          when 'SUPPLIER_REFUND' then 'IN' end
      end;
      if v_exp is null or ln.direction<>v_exp then
        perform erp.raise_err('ERP22','INVALID_STATE',
          format('اتجاه السطر لا يناسب نوع الدفعة %s',pay.payment_type),'line_id='||ln.id);
      end if;
    end if;
    if not ln.f_active then
      perform erp.raise_err('ERP20','ACCOUNT_TYPE_INVALID','الحساب المالي غير فعّال','line_id='||ln.id);
    end if;
    if ln.f_gl is null then
      perform erp.raise_err('ERP22','INVALID_STATE','الحساب المالي غير مرتبط بحساب محاسبي',
        'financial_account_id='||ln.financial_account_id);
    end if;

    if pay.payment_type='REFUND' or pay.reversal_of_payment_id is not null then
      v_rate:=case when ln.currency_id=v_base then 1 else ln.exchange_rate end;
      if v_rate is null or v_rate<=0 then
        perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
          'سعر الصرف الأصلي لسطر الاسترداد غير موجود','line_id='||ln.id);
      end if;
    else
      v_rate:=erp.resolve_rate(ln.currency_id,ln.exchange_rate,pay.payment_date);
    end if;

    v_amt_base:=round(ln.amount*v_rate,4);
    update public.payment_lines set exchange_rate=v_rate where id=ln.id;
    insert into public.financial_transactions(
      financial_account_id,transaction_type,direction,amount,currency_id,pos_session_id,
      source_payment_line_id,reference_type,reference_id,transaction_date,notes
    ) values (
      ln.financial_account_id,'PAYMENT',ln.direction,ln.amount,ln.currency_id,pay.pos_session_id,
      ln.id,'PAYMENT',pay.id,pay.payment_date,ln.notes
    );
    v_lines:=v_lines||erp.jl_line(ln.f_gl,null,ln.currency_id,v_rate,ln.amount,
      ln.direction='OUT',v_amt_base,'حركة نقدية');
    v_net_in:=v_net_in+case when ln.direction='IN' then v_amt_base else -v_amt_base end;
    if rs.id is not null then
      v_lines:=v_lines||erp.payroll_payment_offset(pay.id,rs.gl_account_id,pay.party_id,ln.currency_id,v_rate,
        ln.amount,ln.direction='IN',v_amt_base,rs.name);
    end if;
  end loop;

  if rs.id is null then
    for al in
      select a.*,l.direction as l_dir,l.line_type as l_type,l.exchange_rate as l_rate
      from public.payment_allocations a left join public.payment_lines l on l.id=a.payment_line_id
      where a.payment_id=pay.id order by a.id
    loop
      v_nalloc:=v_nalloc+1;
      if not (
        (pay.payment_type='CUSTOMER_RECEIPT'
          and ((al.allocation_type='DEBT' and al.sale_id is not null)
            or al.allocation_type='ADVANCE'
            or (al.allocation_type='ADVANCE_APPLICATION' and al.sale_id is not null)))
        or
        (pay.payment_type='SUPPLIER_PAYMENT'
          and ((al.allocation_type='DEBT' and al.purchase_invoice_id is not null)
            or al.allocation_type='ADVANCE'
            or (al.allocation_type='ADVANCE_APPLICATION' and al.purchase_invoice_id is not null)))
        or
        (pay.payment_type='REFUND' and al.allocation_type='REFUND'
          and ((al.l_type='CUSTOMER_REFUND' and al.sales_return_id is not null)
            or (al.l_type='SUPPLIER_REFUND' and al.purchase_return_id is not null)))
      ) then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH',
          'نوع التخصيص أو المستند لا يناسب نوع الدفعة','allocation_id='||al.id);
      end if;
      if al.allocation_type='ADVANCE_APPLICATION' then
        if al.payment_line_id is not null then
          perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','تطبيق السلفة لا يرتبط بسطر نقدي');
        end if;
      elsif al.payment_line_id is null then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','التخصيص يتطلب سطر دفع','allocation_id='||al.id);
      end if;

      v_doc_party:=null; v_docrate:=null; v_doc_cur:=null; v_doc_status:=null; v_acct:=null;
      if al.sale_id is not null then
        select s.currency_id,s.exchange_rate,s.doc_status,c.party_id
          into v_doc_cur,v_docrate,v_doc_status,v_doc_party
        from public.sales s left join public.customers c on c.id=s.customer_id
        where s.id=al.sale_id;
        v_acct:=erp.gl('AR_CUSTOMERS',pay.branch_id);
      elsif al.purchase_invoice_id is not null then
        select p.currency_id,p.exchange_rate,p.doc_status,sp.party_id
          into v_doc_cur,v_docrate,v_doc_status,v_doc_party
        from public.purchase_invoices p left join public.suppliers sp on sp.id=p.supplier_id
        where p.id=al.purchase_invoice_id;
        v_acct:=erp.gl('AP_SUPPLIERS',pay.branch_id);
      elsif al.sales_return_id is not null then
        select r.currency_id,s.exchange_rate,r.status,c.party_id
          into v_doc_cur,v_docrate,v_doc_status,v_doc_party
        from public.sales_returns r join public.sales s on s.id=r.sale_id
        left join public.customers c on c.id=s.customer_id where r.id=al.sales_return_id;
        v_acct:=erp.gl('AR_CUSTOMERS',pay.branch_id);
      elsif al.purchase_return_id is not null then
        select r.currency_id,p.exchange_rate,r.status,sp.party_id
          into v_doc_cur,v_docrate,v_doc_status,v_doc_party
        from public.purchase_returns r join public.purchase_invoices p on p.id=r.purchase_invoice_id
        left join public.suppliers sp on sp.id=p.supplier_id where r.id=al.purchase_return_id;
        v_acct:=erp.gl('AP_SUPPLIERS',pay.branch_id);
      end if;
      if al.allocation_type in ('DEBT','ADVANCE_APPLICATION') and v_doc_status is distinct from 'POSTED' then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','لا يُسدَّد إلا مستند مُرحَّل','allocation_id='||al.id);
      end if;
      if al.allocation_type='REFUND' and v_doc_status not in ('DRAFT','POSTED') then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','المرتجع ملغى','allocation_id='||al.id);
      end if;
      v_party:=coalesce(al.party_id,pay.party_id,v_doc_party);
      if v_doc_party is not null and v_party is distinct from v_doc_party then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','طرف الدفعة لا يطابق طرف المستند','allocation_id='||al.id);
      end if;

      if al.allocation_type='ADVANCE' then
        if al.debt_currency_id<>al.source_currency_id or al.settled_amount<>al.source_amount then
          perform erp.raise_err('ERP10','CURRENCY_MISMATCH','السلفة تُسجَّل بعملة الدفع نفسها','allocation_id='||al.id);
        end if;
        if v_party is null then perform erp.raise_err('ERP22','INVALID_STATE','السلفة تتطلب طرفاً محدداً'); end if;
      elsif al.allocation_type in ('ADVANCE_APPLICATION','REFUND')
        or pay.payment_type='REFUND' or pay.reversal_of_payment_id is not null then
        null;
      elsif al.source_currency_id=al.debt_currency_id then
        if al.settled_amount<>al.source_amount then
          perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
            'المبلغ المسدَّد يختلف عن مبلغ المصدر بنفس العملة','allocation_id='||al.id);
        end if;
      else
        v_cross_rate:=(erp.fx_operational_conversion(
          al.source_currency_id,al.debt_currency_id,pay.payment_date,pay.branch_id,
          case when pay.payment_type='CUSTOMER_RECEIPT' then 'RECEIPT' else 'PAYMENT' end
        )->>'rate')::numeric;
        v_expected_settled:=erp.round_currency(al.source_amount*v_cross_rate,al.debt_currency_id);
        if al.exchange_rate is null or round(al.exchange_rate,8)<>round(v_cross_rate,8)
          or al.settled_amount<>v_expected_settled then
          perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
            'سعر الصرف أو مبلغ التسوية لا يطابق السعر المعتمد',
            format('allocation_id=%s;expected_rate=%s;given_rate=%s;expected_settled=%s;given_settled=%s',
              al.id,v_cross_rate,al.exchange_rate,v_expected_settled,al.settled_amount));
        end if;
      end if;

      if al.allocation_type='ADVANCE_APPLICATION' then
        select pa.*,pl.exchange_rate as p_rate,pp.status as p_status,
          pp.payment_type as p_ptype,coalesce(pa.party_id,pp.party_id) as p_party
          into v_par
        from public.payment_allocations pa join public.payments pp on pp.id=pa.payment_id
        left join public.payment_lines pl on pl.id=pa.payment_line_id
        where pa.id=al.parent_allocation_id;
        if v_par.id is null or v_par.p_status<>'POSTED' or v_par.p_ptype<>pay.payment_type
          or v_par.p_party is distinct from v_party or v_par.source_currency_id<>al.source_currency_id then
          perform erp.raise_err('ERP18','DOC_LINK_MISMATCH',
            'السلفة الأصل غير صالحة للتطبيق (غير مُرحَّلة/طرف/عملة/نوع)','allocation_id='||al.id);
        end if;
        select coalesce(sum(c.source_amount),0) into v_used
        from public.payment_allocations c join public.payments cp on cp.id=c.payment_id
        where c.parent_allocation_id=v_par.id and c.allocation_type='ADVANCE_APPLICATION' and cp.status='POSTED';
        if v_used+al.source_amount>v_par.source_amount+0.0001 then
          perform erp.raise_err('ERP22','INVALID_STATE','المبلغ المطبَّق يتجاوز رصيد السلفة',
            format('advance=%s;used=%s;requested=%s',v_par.source_amount,v_used,al.source_amount));
        end if;
        v_lines:=v_lines
          || erp.jl_line(erp.gl(case when pay.payment_type='CUSTOMER_RECEIPT'
            then 'CUSTOMER_ADVANCES' else 'SUPPLIER_ADVANCES' end,pay.branch_id),
            v_party,al.source_currency_id,v_par.p_rate,al.source_amount,
            pay.payment_type<>'CUSTOMER_RECEIPT',round(al.source_amount*v_par.p_rate,4),'تطبيق سلفة')
          || erp.jl_line(v_acct,v_party,al.debt_currency_id,v_docrate,al.settled_amount,
            pay.payment_type='CUSTOMER_RECEIPT',round(al.settled_amount*v_docrate,4),'تسديد بسلفة',not v_plugged);
        v_plugged:=true;
        if pay.payment_type='CUSTOMER_RECEIPT' then
          perform erp.ledger_add(v_party,al.source_currency_id,'ADVANCE',al.source_amount,0,'PAYMENT',pay.id,pay.payment_date);
          perform erp.ledger_add(v_party,al.debt_currency_id,'PAYMENT',0,al.settled_amount,'PAYMENT',pay.id,pay.payment_date);
        else
          perform erp.ledger_add(v_party,al.source_currency_id,'ADVANCE',0,al.source_amount,'PAYMENT',pay.id,pay.payment_date);
          perform erp.ledger_add(v_party,al.debt_currency_id,'PAYMENT',al.settled_amount,0,'PAYMENT',pay.id,pay.payment_date);
        end if;
      else
        v_line_rate:=al.l_rate;
        v_alloc_sum:=v_alloc_sum+case when al.l_dir='IN' then 1 else -1 end*round(al.source_amount*v_line_rate,4);
        v_credit:=(al.l_dir='IN');
        if al.allocation_type='ADVANCE' then
          v_lines:=v_lines||erp.jl_line(erp.gl(case when pay.payment_type='CUSTOMER_RECEIPT'
            then 'CUSTOMER_ADVANCES' else 'SUPPLIER_ADVANCES' end,pay.branch_id),
            v_party,al.source_currency_id,v_line_rate,al.source_amount,v_credit,
            round(al.source_amount*v_line_rate,4),'سلفة',not v_plugged);
          perform erp.ledger_add(v_party,al.source_currency_id,'ADVANCE',
            case when v_credit then 0 else al.source_amount end,
            case when v_credit then al.source_amount else 0 end,'PAYMENT',pay.id,pay.payment_date);
        else
          v_lines:=v_lines||erp.jl_line(v_acct,v_party,al.debt_currency_id,v_docrate,
            al.settled_amount,v_credit,round(al.settled_amount*v_docrate,4),'تسوية ذمة',not v_plugged);
          perform erp.ledger_add(v_party,al.debt_currency_id,'PAYMENT',
            case when v_credit then 0 else al.settled_amount end,
            case when v_credit then al.settled_amount else 0 end,'PAYMENT',pay.id,pay.payment_date);
        end if;
        v_plugged:=true;
      end if;
    end loop;

    if pay.payment_type='REFUND' or pay.reversal_of_payment_id is not null then
      v_tol_d:=0.02;
    else
      v_tol_d:=erp.rounding_tolerance(v_base)*greatest(v_nlines,1);
    end if;
    if v_nlines>0 and abs(v_net_in-v_alloc_sum)>v_tol_d then
      perform erp.raise_err('ERP22','INVALID_STATE',
        'المبالغ النقدية غير مخصَّصة بالكامل على مستندات/سلفة',
        format('cash_net_base=%s;allocated_base=%s;tolerance=%s',v_net_in,v_alloc_sum,v_tol_d));
    end if;

    for v_rem in
      select 'SALE' as k,sale_id as id,sum(settled_amount) as s
      from public.payment_allocations where payment_id=pay.id and sale_id is not null
        and allocation_type in ('DEBT','ADVANCE_APPLICATION') group by sale_id
      union all
      select 'PURCHASE',purchase_invoice_id,sum(settled_amount)
      from public.payment_allocations where payment_id=pay.id and purchase_invoice_id is not null
        and allocation_type in ('DEBT','ADVANCE_APPLICATION') group by purchase_invoice_id
    loop
      select o_due,o_paid,o_cur into v_ret_total,v_ref_total,v_doc_cur
      from erp.doc_due_paid(v_rem.k,v_rem.id);
      if v_rem.s>(v_ret_total-v_ref_total)+erp.rounding_tolerance(v_doc_cur) then
        perform erp.raise_err('ERP22','INVALID_STATE','المبلغ المخصَّص يتجاوز المتبقي على المستند',
          format('doc=%s:%s;remaining=%s;allocated=%s',v_rem.k,v_rem.id,v_ret_total-v_ref_total,v_rem.s));
      end if;
    end loop;
  end if;

  select coalesce(sum((e->>'db')::numeric),0),coalesce(sum((e->>'cb')::numeric),0)
    into v_dr,v_cr from jsonb_array_elements(v_lines) e;
  v_diff:=v_dr-v_cr;
  if v_diff>0.001 then
    v_lines:=v_lines||erp.jl_line(erp.gl('FX_GAIN',pay.branch_id),null,v_base,1,
      v_diff,true,v_diff,'أرباح فروق العملة');
  elsif v_diff< -0.001 then
    v_lines:=v_lines||erp.jl_line(erp.gl('FX_LOSS',pay.branch_id),null,v_base,1,
      -v_diff,false,-v_diff,'خسائر فروق العملة');
  end if;

  v_jid:=erp.post_journal(v_date,pay.branch_id,'دفعة #'||pay.id,'PAYMENT',pay.id,v_lines);
  update public.payments set status='POSTED' where id=pay.id;
  for v_rem in
    select distinct 'SALE' as k,sale_id as id from public.payment_allocations
    where payment_id=pay.id and sale_id is not null
    union
    select 'PURCHASE',purchase_invoice_id from public.payment_allocations
    where payment_id=pay.id and purchase_invoice_id is not null
  loop
    perform erp.refresh_payment_status(v_rem.k,v_rem.id);
  end loop;
  return jsonb_build_object('payment_id',pay.id,'lines',v_nlines,'allocations',v_nalloc,
    'fx_difference_base',round(v_diff,4),'journal_id',v_jid);
end
$function$;

CREATE OR REPLACE FUNCTION erp.guard_purchase_draft_refund()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_return_id bigint;
begin
  if new.purchase_return_id is null or new.allocation_type <> 'REFUND' then
    return new;
  end if;
  if exists (select 1 from public.payments
      where id=new.payment_id and reversal_of_payment_id is not null) then
    return new;
  end if;
  select id into v_return_id from public.purchase_returns
    where id=new.purchase_return_id and status='DRAFT' and settlement_method='CASH_REFUND'
      and erp.can_access_branch(branch_id, true)
    for update;
  if found and exists (
    select 1 from public.payment_allocations a join public.payments p on p.id=a.payment_id
    where a.purchase_return_id=v_return_id and a.allocation_type='REFUND'
      and p.id<>new.payment_id and p.payment_type='REFUND'
      and p.status in ('DRAFT','POSTED','REVERSED') and p.reversal_of_payment_id is null
  ) then
    perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','A supplier refund voucher already exists');
  end if;
  return new;
end
$function$;

drop trigger trg_pur04_reserved_return on public.purchase_returns;
drop trigger trg_pur04_reserved_item on public.purchase_return_items;
drop function erp.pur04_guard_reserved_return();
drop function public.purchase_return_quote(bigint),public.purchase_return_stock_available(bigint),public.get_or_create_purchase_return_refund_draft(bigint),public.purchase_return_totals(bigint),erp.pur04_validate_refund_payment(bigint),erp.pur04_refund_reserved(bigint),erp.pur04_stock_ok(bigint,boolean),erp.pur04_return_lines(bigint),erp.pur04_return_scope(bigint);
drop table erp.purchase_return_refund_drafts;
notify pgrst,'reload schema';
