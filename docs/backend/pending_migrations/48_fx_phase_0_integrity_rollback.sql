-- FX phase 0 integrity rollback. Restore pre-migration definitions captured from the live test database.
begin;

drop trigger if exists trg_00_fx_rate_guard on public.expenses;
drop trigger if exists trg_00_fx_rate_guard on public.purchase_invoices;

drop function if exists public.get_purchase_fx_rate(bigint,date);
drop function if exists public.save_purchase_invoice_draft_fx(bigint,jsonb,jsonb);
drop function if exists erp.resolve_purchase_rate(bigint,numeric,timestamp with time zone,text);
drop function if exists erp.purchase_invoice_fx_guard();
drop function if exists erp.expense_fx_guard();

alter table public.purchase_invoices
  drop constraint if exists fk_purchase_invoice_fx_reference_rate,
  drop column if exists exchange_rate_set_by,
  drop column if exists exchange_rate_reference_id,
  drop column if exists exchange_rate_reference,
  drop column if exists exchange_rate_reason;

alter table public.sales alter column exchange_rate set default 1;
alter table public.expenses alter column exchange_rate set default 1;
alter table public.purchase_invoices alter column exchange_rate set default 1;

drop policy if exists p_delete on public.exchange_rates;
drop policy if exists p_insert on public.exchange_rates;
drop policy if exists p_update on public.exchange_rates;
create policy p_delete on public.exchange_rates for delete to authenticated
  using ((select erp.has_any_permission('{fx.rate.manage,fx.rate.manual}'::text[])));
create policy p_insert on public.exchange_rates for insert to authenticated
  with check ((select erp.has_any_permission('{fx.rate.manage,fx.rate.manual}'::text[])));
create policy p_update on public.exchange_rates for update to authenticated
  using ((select erp.has_any_permission('{fx.rate.manage,fx.rate.manual}'::text[])))
  with check ((select erp.has_any_permission('{fx.rate.manage,fx.rate.manual}'::text[])));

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


CREATE OR REPLACE FUNCTION public.post_money_transfer(p_transfer_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  t public.money_transfers; fa_from public.financial_accounts; fa_to public.financial_accounts;
  v_base bigint := erp.base_currency_id();
  v_rate_from numeric; v_rate_to numeric; v_base_from numeric; v_base_to numeric; v_diff numeric;
  v_lines jsonb; v_jid bigint; v_branch bigint;
begin
  select * into t from public.money_transfers where id = p_transfer_id for update;
  if t.id is null then perform erp.raise_err('ERP22','INVALID_STATE','التحويل المالي غير موجود'); end if;
  perform erp.require_perm(array['finance.manage']);
  if t.status <> 'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يمكن ترحيل تحويل مالي حالته %s', t.status));
  end if;

  select * into fa_from from public.financial_accounts where id = t.from_account_id;
  select * into fa_to   from public.financial_accounts where id = t.to_account_id;
  if fa_from.id is null or fa_to.id is null or not fa_from.is_active or not fa_to.is_active then
    perform erp.raise_err('ERP20','ACCOUNT_TYPE_INVALID','أحد الحسابين المالّيين غير موجود أو غير فعّال');
  end if;
  if fa_from.gl_account_id is null or fa_to.gl_account_id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','أحد الحسابين المالّيين غير مرتبط بحساب محاسبي');
  end if;
  if fa_from.branch_id is not null then perform erp.require_branch(fa_from.branch_id); end if;
  if fa_to.branch_id   is not null then perform erp.require_branch(fa_to.branch_id);   end if;
  v_branch := coalesce(fa_from.branch_id, fa_to.branch_id);

  if fa_from.currency_id <> fa_to.currency_id then
    if t.exchange_rate is null
       or abs(t.to_amount - t.from_amount * t.exchange_rate) > erp.rounding_tolerance(fa_to.currency_id) + 0.0001 then
      perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','سعر الصرف لا يطابق مبلغي التحويل (المستلم = المرسل × السعر)',
        format('from=%s;to=%s;rate=%s', t.from_amount, t.to_amount, t.exchange_rate));
    end if;
  elsif t.from_amount <> t.to_amount then
    perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','الحسابان بنفس العملة: يجب تساوي المبلغين');
  end if;
  perform erp.assert_period_open(erp.local_date(t.transfer_date));

  v_rate_from := erp.resolve_rate(fa_from.currency_id, null, t.transfer_date);
  v_rate_to   := erp.resolve_rate(fa_to.currency_id,   null, t.transfer_date);
  v_base_from := round(t.from_amount * v_rate_from, 4);
  v_base_to   := round(t.to_amount   * v_rate_to,   4);
  v_diff := v_base_to - v_base_from;
  perform erp.sys_begin();

  -- الأثر 1: حركتان ماليتان (صادر ووارد)
  insert into public.financial_transactions (financial_account_id, transaction_type, direction, amount, currency_id,
                                             source_money_transfer_id, reference_type, reference_id, transaction_date, notes)
  values (fa_from.id, 'TRANSFER', 'OUT', t.from_amount, fa_from.currency_id, t.id, 'MONEY_TRANSFER', t.id, t.transfer_date, t.notes),
         (fa_to.id,   'TRANSFER', 'IN',  t.to_amount,   fa_to.currency_id,   t.id, 'MONEY_TRANSFER', t.id, t.transfer_date, t.notes);

  -- الأثر 2: القيد (مع فرق الصرف إن اختلفت العملتان)
  v_lines := jsonb_build_array(
    erp.jl_line(fa_to.gl_account_id,   null, fa_to.currency_id,   v_rate_to,   t.to_amount,   false, v_base_to,   'تحويل وارد'),
    erp.jl_line(fa_from.gl_account_id, null, fa_from.currency_id, v_rate_from, t.from_amount, true,  v_base_from, 'تحويل صادر'));
  if v_diff > 0 then
    v_lines := v_lines || erp.jl_line(erp.gl('FX_GAIN', v_branch), null, v_base, 1, v_diff, true, v_diff, 'أرباح فروق العملة');
  elsif v_diff < 0 then
    v_lines := v_lines || erp.jl_line(erp.gl('FX_LOSS', v_branch), null, v_base, 1, -v_diff, false, -v_diff, 'خسائر فروق العملة');
  end if;
  v_jid := erp.post_journal(erp.local_date(t.transfer_date), v_branch, 'تحويل مالي #' || t.id, 'MONEY_TRANSFER', t.id, v_lines);

  update public.money_transfers set status = 'POSTED' where id = t.id;
  return jsonb_build_object('transfer_id', t.id, 'from_amount', t.from_amount, 'to_amount', t.to_amount,
                            'fx_difference_base', round(v_diff, 4), 'journal_id', v_jid);
end $function$


notify pgrst, 'reload schema';
commit;
