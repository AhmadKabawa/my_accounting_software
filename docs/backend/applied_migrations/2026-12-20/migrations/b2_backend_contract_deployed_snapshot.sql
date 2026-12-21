-- DEPLOYED-DEFINITION SNAPSHOT — NOT THE ORIGINAL MIGRATION PAYLOAD.
-- Source: pg_get_functiondef / pg_get_triggerdef on the test project
-- "test vaude store with claude" (mgtkjmkaydqrugvhplci), 2026-12-20.
-- Recorded migration versions:
--   20261220223606 b2_purchase_invoice_atomic_save_and_guards
--   20261220223616 b2_fix_save_draft_keep_new_items
--   20261220223742 b71_harden_protect_posted_children_invoker
--
-- The definitions below describe the deployed state after those migrations.
-- Do not blindly replay this snapshot on an already-migrated database.
-- This file is archived under applied_migrations, not pending_migrations.

BEGIN;

-- erp.guard_purchase_item_warehouse
CREATE OR REPLACE FUNCTION erp.guard_purchase_item_warehouse()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare w public.warehouses; v_branch bigint;
begin
  if tg_op = 'UPDATE' and new.warehouse_id = old.warehouse_id and new.purchase_invoice_id = old.purchase_invoice_id then
    return new;
  end if;
  select * into w from public.warehouses where id = new.warehouse_id;
  select branch_id into v_branch from public.purchase_invoices where id = new.purchase_invoice_id;
  if w.id is null or not w.is_active then
    perform erp.raise_err('ERP22','INVALID_STATE','المستودع غير موجود أو غير فعّال', format('warehouse_id=%s', new.warehouse_id));
  end if;
  if w.branch_id is not null and w.branch_id is distinct from v_branch then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','المستودع لا يتبع فرع الفاتورة', format('warehouse_id=%s;invoice_branch=%s', w.id, v_branch));
  end if;
  return new;
end $function$
;

-- erp.protect_posted_children
CREATE OR REPLACE FUNCTION erp.protect_posted_children()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
  v_parent text := tg_argv[0];
  v_fk     text := tg_argv[1];
  v_col    text := tg_argv[2];
  v_ins_ok boolean := coalesce(tg_argv[3], 'N') = 'Y';
  v_id     bigint;
  v_status text;
begin
  if current_user = 'postgres' and erp.sys_active() then return coalesce(new, old); end if;
  if tg_op = 'INSERT' and v_ins_ok then return new; end if;
  for v_id in
    select distinct x from unnest(array[(to_jsonb(old) ->> v_fk)::bigint, (to_jsonb(new) ->> v_fk)::bigint]) x
    where x is not null
  loop
    v_status := erp.doc_status_of(v_parent, v_col, v_id);
    if v_status is not null and v_status <> 'DRAFT' then
      perform erp.raise_err('ERP03','DOC_ITEMS_LOCKED',
        format('لا يجوز تعديل بنود المستند (%s) رقم %s وحالته %s', v_parent, v_id, v_status));
    end if;
  end loop;
  return coalesce(new, old);
end $function$
;

-- public.post_opening_stock
CREATE OR REPLACE FUNCTION public.post_opening_stock(p_warehouse bigint, p_date timestamp with time zone, p_items jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  w public.warehouses; it jsonb;
  v_base bigint := erp.base_currency_id(); v_at timestamptz := coalesce(p_date, now());
  v_var bigint; v_qty numeric; v_cost numeric; v_cur bigint; v_cost_base numeric;
  v_total numeric := 0; v_n int := 0; v_jid bigint;
begin
  perform erp.require_perm(array['accounting.manage']);
  select * into w from public.warehouses x where x.id = p_warehouse;
  if w.id is null or not w.is_active then
    perform erp.raise_err('ERP22','INVALID_STATE','المستودع غير موجود أو غير فعّال');
  end if;
  if w.branch_id is not null then perform erp.require_branch(w.branch_id); end if;
  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    perform erp.raise_err('ERP22','INVALID_STATE','لا توجد أصناف في الرصيد الافتتاحي');
  end if;

  perform erp.sys_begin();
  for it in select e from jsonb_array_elements(p_items) e loop
    v_var  := (it ->> 'variant_id')::bigint;
    v_qty  := (it ->> 'quantity')::numeric;
    v_cost := (it ->> 'unit_cost')::numeric;
    v_cur  := coalesce((it ->> 'currency_id')::bigint, v_base);
    if v_var is null or not exists (select 1 from public.product_variants pv where pv.id = v_var) then
      perform erp.raise_err('ERP22','INVALID_STATE','صنف غير موجود في الرصيد الافتتاحي', 'variant_id=' || coalesce(v_var::text, 'null'));
    end if;
    if v_qty is null or v_qty <= 0 then
      perform erp.raise_err('ERP22','INVALID_STATE','الكمية الافتتاحية يجب أن تكون أكبر من صفر', 'variant_id=' || v_var);
    end if;
    if v_cost is null or v_cost <= 0 then
      perform erp.raise_err('ERP22','INVALID_STATE','التكلفة مطلوبة للرصيد الافتتاحي ويجب أن تكون أكبر من صفر', 'variant_id=' || v_var);
    end if;
    if exists (select 1 from public.stock_movements m
                where m.variant_id = v_var and m.warehouse_id = p_warehouse and m.movement_type = 'OPENING') then
      perform erp.raise_err('ERP22','INVALID_STATE','رصيد افتتاحي مسجّل مسبقاً لهذا الصنف في هذا المستودع',
        format('variant_id=%s;warehouse_id=%s', v_var, p_warehouse));
    end if;

    v_cost_base := case when v_cur = v_base then v_cost else v_cost * erp.resolve_rate(v_cur, null, v_at) end;
    perform erp.apply_purchase_cost(v_var, v_qty, v_cost_base);
    perform erp.stock_move(v_var, p_warehouse, 'OPENING', v_qty, v_cost, v_cur, 'OPENING', null, null, v_at, 'رصيد افتتاحي');
    v_total := v_total + round(v_qty * v_cost_base, 4);
    v_n := v_n + 1;
  end loop;

  if v_total > 0 then
    v_jid := erp.post_journal(erp.local_date(v_at), w.branch_id, 'رصيد افتتاحي للمخزون - ' || w.code, 'OPENING_STOCK', p_warehouse,
      jsonb_build_array(
        jsonb_build_object('acct', erp.gl('INVENTORY', w.branch_id), 'd', v_total, 'desc', 'مخزون افتتاحي'),
        jsonb_build_object('acct', erp.gl('OPENING_BALANCE_EQUITY', w.branch_id), 'c', v_total, 'desc', 'أرصدة افتتاحية')));
  end if;
  return jsonb_build_object('warehouse_id', p_warehouse, 'items', v_n, 'total_base', v_total, 'journal_id', v_jid);
end $function$
;

-- public.save_purchase_invoice_draft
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
;

-- Branch/activity guard for purchase invoice item warehouses.
DROP TRIGGER IF EXISTS trg_guard_item_warehouse
  ON public.purchase_invoice_items;
CREATE TRIGGER trg_guard_item_warehouse BEFORE INSERT OR UPDATE OF warehouse_id, purchase_invoice_id ON public.purchase_invoice_items FOR EACH ROW EXECUTE FUNCTION erp.guard_purchase_item_warehouse();

COMMIT;
