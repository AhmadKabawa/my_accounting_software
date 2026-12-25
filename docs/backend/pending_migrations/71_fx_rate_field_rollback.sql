-- Revert before dependent client rollout. This guard avoids making saved drafts unpostable
-- or removing audit fields from newly recorded manual cost adjustments.
do $fx$
begin
  if exists(select 1 from public.purchase_invoices where
       doc_status='DRAFT' and (fx_selection is not null or exchange_rate_set_by is not null and exchange_rate_reason is null))
     or exists(select 1 from public.purchase_invoices where exchange_rate_set_by is not null
       and (exchange_rate_reason is null or exchange_rate_reference_id is null))
     or exists(select 1 from public.cost_adjustments where fx_manual_by is not null) then
    raise exception 'FX-71 rollback would discard recorded FX audit data or invalidate a saved draft';
  end if;
end
$fx$;

drop trigger trg_00_fx_rate_guard on public.purchase_invoices;

CREATE OR REPLACE FUNCTION erp.purchase_invoice_fx_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_at timestamptz;
  v_expected numeric;
  v_reference_id bigint;
  v_rate numeric;
  v_user uuid:=auth.uid();
begin
  if tg_op='INSERT' and (
       new.exchange_rate_reference is not null
       or new.exchange_rate_reference_id is not null
       or new.exchange_rate_set_by is not null
     ) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED',
      'بيانات مرجع السعر اليدوي يحددها الخادم فقط');
  end if;
  if tg_op='UPDATE' and (
       new.exchange_rate_reference is distinct from old.exchange_rate_reference
       or new.exchange_rate_reference_id is distinct from old.exchange_rate_reference_id
       or new.exchange_rate_set_by is distinct from old.exchange_rate_set_by
     ) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED',
      'بيانات مرجع السعر اليدوي يحددها الخادم فقط');
  end if;

  if new.doc_status<>'DRAFT' then return new; end if;
  if tg_op='UPDATE'
     and new.currency_id is not distinct from old.currency_id
     and new.invoice_date is not distinct from old.invoice_date
     and new.exchange_rate is not distinct from old.exchange_rate
     and new.exchange_rate_reason is not distinct from old.exchange_rate_reason then
    return new;
  end if;

  v_at:=((new.invoice_date+1)::timestamp at time zone
    coalesce(nullif(erp.get_setting('TIMEZONE',new.branch_id,v_user),''),'UTC'))
    - interval '1 microsecond';
  v_expected:=erp.resolve_rate(new.currency_id,null,v_at);
  v_rate:=erp.resolve_purchase_rate(new.currency_id,new.exchange_rate,v_at,
    new.exchange_rate_reason,new.branch_id,v_user);

  if round(v_rate,8)=round(v_expected,8) then
    new.exchange_rate:=v_expected;
    new.exchange_rate_reason:=null;
    new.exchange_rate_reference:=null;
    new.exchange_rate_reference_id:=null;
    new.exchange_rate_set_by:=null;
    return new;
  end if;

  select e.id into v_reference_id
  from public.exchange_rates e
  where e.is_approved and e.rate_date<=v_at
    and ((e.from_currency_id=new.currency_id and e.to_currency_id=erp.base_currency_id())
      or (e.from_currency_id=erp.base_currency_id() and e.to_currency_id=new.currency_id))
  order by e.rate_date desc,e.id desc limit 1;
  if v_reference_id is null then
    perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
      'لا يوجد سعر صرف معتمد يمكن استخدامه مرجعاً للسعر اليدوي');
  end if;

  new.exchange_rate:=v_rate;
  new.exchange_rate_reason:=nullif(btrim(new.exchange_rate_reason),'');
  new.exchange_rate_reference:=v_expected;
  new.exchange_rate_reference_id:=v_reference_id;
  new.exchange_rate_set_by:=v_user;
  return new;
end
$function$;

CREATE OR REPLACE FUNCTION public.get_purchase_fx_rate(p_currency_id bigint, p_invoice_date date, p_branch_id bigint DEFAULT NULL::bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_at timestamptz;
  v_result jsonb;
begin
  if auth.uid() is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','تسجيل الدخول مطلوب');
  end if;
  perform erp.require_perm(array['purchasing.view','purchasing.create','purchasing.post']);
  perform erp.require_branch(p_branch_id);
  if p_invoice_date is null then
    perform erp.raise_err('ERP22','INVALID_STATE','تاريخ فاتورة الشراء غير صالح');
  end if;
  v_at:=((p_invoice_date+1)::timestamp at time zone
    coalesce(nullif(erp.get_setting('TIMEZONE',p_branch_id,auth.uid()),''),'UTC'))
    - interval '1 microsecond';
  v_result:=erp.fx_quote(
    p_currency_id,erp.fx_side('COST_PURCHASE'),v_at,p_branch_id);
  return v_result;
end
$function$;

CREATE OR REPLACE FUNCTION public.get_cost_fx_quote(p_currency bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_side text:=erp.fx_side('COST_PURCHASE'); v_quote jsonb;
begin
  if auth.uid() is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Login required'); end if;
  perform erp.require_perm(array['costs.manage']);
  v_quote:=erp.fx_quote(p_currency,v_side,now(),null);
  return v_quote || jsonb_build_object('book_quote',(erp.fx_quote(p_currency,'BOOK',now(),null)->>'quote')::numeric);
end
$function$;

CREATE OR REPLACE FUNCTION public.save_purchase_invoice_draft(p_invoice_id bigint, p_header jsonb, p_items jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
  v_old public.purchase_invoices;
  v_id bigint;
  v_supplier bigint; v_branch bigint; v_cur bigint; v_rate numeric;
  v_date date; v_due date; v_number text; v_notes text; v_disc numeric;
  v_rate_reason text;
  v_sub numeric:=0; v_tax numeric:=0; v_total numeric;
  it jsonb; v_item_id bigint; v_var bigint; v_wh bigint; v_qty numeric;
  v_cost numeric; v_ld numeric; v_taxrate bigint; v_tax_amt numeric;
  v_gross numeric; v_net numeric; v_inotes text;
  v_ids bigint[]:='{}'; v_n int:=0; w public.warehouses;
begin
  perform erp.require_perm(array['purchasing.create','purchasing.post']);
  if p_header is null or jsonb_typeof(p_header)<>'object' then
    perform erp.raise_err('ERP22','INVALID_STATE','رأس الفاتورة غير صالح');
  end if;
  if p_items is null or jsonb_typeof(p_items)<>'array' or jsonb_array_length(p_items)=0 then
    perform erp.raise_err('ERP22','INVALID_STATE','الفاتورة بلا بنود');
  end if;
  if p_header ?| array['subtotal','tax','total_amount','total_base','doc_status',
    'payment_status','posted_at','exchange_rate_reference','exchange_rate_reference_id',
    'exchange_rate_set_by'] then
    perform erp.raise_err('ERP22','INVALID_STATE',
      'حقول المجاميع والحالة ومرجع السعر اليدوي تحسبها الخادم ولا تُرسل من العميل');
  end if;
  if exists(select 1 from jsonb_array_elements(p_items) e
    where e ?| array['total_cost','purchase_invoice_id']) then
    perform erp.raise_err('ERP22','INVALID_STATE','إجمالي البند يحسبه الخادم ولا يُرسل من العميل');
  end if;

  v_supplier:=(p_header->>'supplier_id')::bigint;
  v_branch:=(p_header->>'branch_id')::bigint;
  v_cur:=(p_header->>'currency_id')::bigint;
  v_rate:=nullif(p_header->>'exchange_rate','')::numeric;
  v_date:=(p_header->>'invoice_date')::date;
  v_due:=(p_header->>'due_date')::date;
  v_number:=nullif(btrim(p_header->>'invoice_number'),'');
  v_notes:=nullif(btrim(p_header->>'notes'),'');
  v_disc:=coalesce((p_header->>'discount')::numeric,0);
  v_rate_reason:=nullif(btrim(p_header->>'exchange_rate_reason'),'');

  if v_supplier is null or v_branch is null or v_cur is null or v_date is null then
    perform erp.raise_err('ERP22','INVALID_STATE','المورد والفرع والعملة وتاريخ الفاتورة مطلوبة');
  end if;
  if v_rate is not null and v_rate<=0 then
    perform erp.raise_err('ERP22','INVALID_STATE','سعر الصرف يجب أن يكون موجباً');
  end if;
  if v_disc<0 then perform erp.raise_err('ERP22','INVALID_STATE','خصم الفاتورة لا يكون سالباً'); end if;
  if v_due is not null and v_due<v_date then
    perform erp.raise_err('ERP22','INVALID_STATE','تاريخ الاستحقاق قبل تاريخ الفاتورة');
  end if;
  if not exists(select 1 from public.suppliers s where s.id=v_supplier and s.is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE','المورد غير موجود أو غير فعّال');
  end if;
  if not exists(select 1 from public.currencies c where c.id=v_cur) then
    perform erp.raise_err('ERP22','INVALID_STATE','العملة غير موجودة');
  end if;

  if p_invoice_id is not null then
    select * into v_old from public.purchase_invoices where id=p_invoice_id for update;
    if v_old.id is null then perform erp.raise_err('ERP22','INVALID_STATE','فاتورة الشراء غير موجودة'); end if;
    if v_old.doc_status<>'DRAFT' then
      perform erp.raise_err('ERP03','DOC_ITEMS_LOCKED',format('لا يمكن تعديل فاتورة حالتها %s',v_old.doc_status));
    end if;
    perform erp.require_branch(v_old.branch_id);
    if not (p_header ? 'exchange_rate_reason') then
      v_rate_reason:=v_old.exchange_rate_reason;
    end if;
  end if;
  perform erp.require_branch(v_branch);

  for it in select e from jsonb_array_elements(p_items) e loop
    v_item_id:=(it->>'id')::bigint;
    v_var:=(it->>'variant_id')::bigint;
    v_wh:=(it->>'warehouse_id')::bigint;
    v_qty:=(it->>'quantity')::numeric;
    v_cost:=(it->>'unit_cost')::numeric;
    v_ld:=coalesce((it->>'discount')::numeric,0);
    v_taxrate:=(it->>'tax_rate_id')::bigint;
    v_tax_amt:=round(coalesce((it->>'tax_amount')::numeric,0),4);

    if v_var is null or not exists(select 1 from public.product_variants pv where pv.id=v_var and pv.is_active) then
      perform erp.raise_err('ERP22','INVALID_STATE','صنف غير موجود أو غير فعّال',
        format('variant_id=%s',coalesce(v_var::text,'null')));
    end if;
    select * into w from public.warehouses x where x.id=v_wh;
    if w.id is null or not w.is_active then
      perform erp.raise_err('ERP22','INVALID_STATE','المستودع غير موجود أو غير فعّال',
        format('warehouse_id=%s',coalesce(v_wh::text,'null')));
    end if;
    if w.branch_id is not null and w.branch_id<>v_branch then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','المستودع لا يتبع فرع الفاتورة',
        format('warehouse_id=%s;branch_id=%s',w.id,v_branch));
    end if;
    if v_qty is null or v_qty<=0 then perform erp.raise_err('ERP22','INVALID_STATE','الكمية يجب أن تكون أكبر من صفر'); end if;
    if v_cost is null or v_cost<=0 then perform erp.raise_err('ERP22','INVALID_STATE','تكلفة الوحدة يجب أن تكون أكبر من صفر'); end if;
    v_gross:=round(v_qty*v_cost,4);
    if v_ld<0 or v_ld>v_gross then perform erp.raise_err('ERP22','INVALID_STATE','خصم البند غير صالح أو يتجاوز قيمته'); end if;
    if v_tax_amt<0 then perform erp.raise_err('ERP22','INVALID_STATE','ضريبة البند لا تكون سالبة'); end if;
    if v_taxrate is not null and not exists(select 1 from public.tax_rates t where t.id=v_taxrate and t.is_active) then
      perform erp.raise_err('ERP22','INVALID_STATE','معدل الضريبة غير موجود أو غير فعّال');
    end if;
    if v_item_id is not null then
      if v_item_id=any(v_ids) then perform erp.raise_err('ERP22','INVALID_STATE','بند مكرر في الطلب'); end if;
      if p_invoice_id is null or not exists(select 1 from public.purchase_invoice_items i
        where i.id=v_item_id and i.purchase_invoice_id=p_invoice_id) then
        perform erp.raise_err('ERP22','INVALID_STATE','بند لا يتبع هذه الفاتورة',format('item_id=%s',v_item_id));
      end if;
      v_ids:=v_ids||v_item_id;
    end if;
    v_sub:=v_sub+(v_gross-v_ld);
    v_tax:=v_tax+v_tax_amt;
  end loop;

  if v_disc>v_sub then perform erp.raise_err('ERP22','INVALID_STATE','خصم الفاتورة يتجاوز إجمالي البنود'); end if;
  v_total:=v_sub-v_disc+v_tax;

  if p_invoice_id is null then
    insert into public.purchase_invoices(
      supplier_id,branch_id,currency_id,exchange_rate,exchange_rate_reason,
      invoice_number,invoice_date,due_date,subtotal,discount,tax,total_amount,notes
    ) values (
      v_supplier,v_branch,v_cur,v_rate,v_rate_reason,
      v_number,v_date,v_due,v_sub,v_disc,v_tax,v_total,v_notes
    ) returning id into v_id;
  else
    v_id:=p_invoice_id;
    update public.purchase_invoices
    set supplier_id=v_supplier,branch_id=v_branch,currency_id=v_cur,
        exchange_rate=v_rate,exchange_rate_reason=v_rate_reason,
        invoice_number=v_number,invoice_date=v_date,due_date=v_due,
        subtotal=v_sub,discount=v_disc,tax=v_tax,total_amount=v_total,notes=v_notes
    where id=v_id;
  end if;

  for it in select e from jsonb_array_elements(p_items) e loop
    v_item_id:=(it->>'id')::bigint;
    v_qty:=(it->>'quantity')::numeric;
    v_cost:=(it->>'unit_cost')::numeric;
    v_ld:=coalesce((it->>'discount')::numeric,0);
    v_tax_amt:=round(coalesce((it->>'tax_amount')::numeric,0),4);
    v_net:=round(v_qty*v_cost,4)-v_ld;
    v_inotes:=nullif(btrim(it->>'notes'),'');
    if v_item_id is not null then
      update public.purchase_invoice_items
      set variant_id=(it->>'variant_id')::bigint,warehouse_id=(it->>'warehouse_id')::bigint,
          quantity=v_qty,unit_cost=v_cost,discount=v_ld,tax_rate_id=(it->>'tax_rate_id')::bigint,
          tax_amount=v_tax_amt,total_cost=v_net+v_tax_amt,notes=v_inotes
      where id=v_item_id and purchase_invoice_id=v_id;
    else
      insert into public.purchase_invoice_items(
        purchase_invoice_id,variant_id,warehouse_id,quantity,unit_cost,discount,
        tax_rate_id,tax_amount,total_cost,notes
      ) values (
        v_id,(it->>'variant_id')::bigint,(it->>'warehouse_id')::bigint,
        v_qty,v_cost,v_ld,(it->>'tax_rate_id')::bigint,v_tax_amt,v_net+v_tax_amt,v_inotes
      ) returning id into v_item_id;
    end if;
    v_ids:=v_ids||v_item_id;
    v_n:=v_n+1;
  end loop;

  if p_invoice_id is not null then
    delete from public.purchase_invoice_items where purchase_invoice_id=v_id and id<>all(v_ids);
  end if;

  return jsonb_build_object('invoice_id',v_id,'subtotal',v_sub,'discount',v_disc,
    'tax',v_tax,'total_amount',v_total,'items',v_n);
exception
  when invalid_text_representation or numeric_value_out_of_range
    or datetime_field_overflow or invalid_datetime_format or null_value_not_allowed then
    perform erp.raise_err('ERP22','INVALID_STATE',
      'بيانات الفاتورة غير صالحة (نوع أو قيمة غير صحيحة)',sqlerrm);
    return null;
end
$function$;

CREATE OR REPLACE FUNCTION public.post_purchase_invoice(p_invoice_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  p public.purchase_invoices; it record; v_rate numeric; v_rate_at timestamptz;
  v_party bigint; v_sub numeric; v_tax numeric; v_net numeric; v_alloc numeric;
  v_cost numeric; v_unit numeric; v_inv numeric:=0; v_lines jsonb; v_jid bigint; v_date date;
begin
  select * into p from public.purchase_invoices where id=p_invoice_id for update;
  if p.id is null then perform erp.raise_err('ERP22','INVALID_STATE','فاتورة الشراء غير موجودة'); end if;
  perform erp.require_perm(array['purchasing.post']);
  perform erp.require_branch(p.branch_id);
  if p.doc_status<>'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION',format('لا يمكن ترحيل فاتورة حالتها %s',p.doc_status));
  end if;
  if not exists(select 1 from public.purchase_invoice_items where purchase_invoice_id=p.id) then
    perform erp.raise_err('ERP22','INVALID_STATE','الفاتورة بلا بنود');
  end if;
  if exists(select 1 from public.purchase_invoice_items
    where purchase_invoice_id=p.id and discount>round(quantity*unit_cost,4)) then
    perform erp.raise_err('ERP22','INVALID_STATE','خصم بند يتجاوز قيمته');
  end if;

  select coalesce(sum(round(quantity*unit_cost,4)-discount),0),
         coalesce(sum(tax_amount),0)
    into v_sub,v_tax
  from public.purchase_invoice_items where purchase_invoice_id=p.id;
  if abs(p.subtotal-v_sub)>0.01 or abs(p.tax-v_tax)>0.01 then
    perform erp.raise_err('ERP22','INVALID_STATE','مجاميع الفاتورة لا تطابق بنودها',
      format('header_subtotal=%s;items=%s;header_tax=%s;items_tax=%s',p.subtotal,v_sub,p.tax,v_tax));
  end if;
  if p.discount>v_sub then perform erp.raise_err('ERP22','INVALID_STATE','خصم الفاتورة يتجاوز إجمالي البنود'); end if;

  v_rate_at:=((p.invoice_date+1)::timestamp at time zone
    coalesce(nullif(erp.get_setting('TIMEZONE',p.branch_id,auth.uid()),''),'UTC'))
    - interval '1 microsecond';
  if p.exchange_rate_set_by is not null then
    if nullif(btrim(p.exchange_rate_reason),'') is null
       or p.exchange_rate_reference is null or p.exchange_rate_reference_id is null then
      perform erp.raise_err('ERP22','INVALID_STATE','بيانات اعتماد سعر الصرف اليدوي غير مكتملة');
    end if;
    v_rate:=p.exchange_rate;
  else
    v_rate:=erp.resolve_rate(p.currency_id,p.exchange_rate,v_rate_at);
  end if;

  v_date:=p.invoice_date;
  select s.party_id into v_party from public.suppliers s where s.id=p.supplier_id;
  perform erp.sys_begin();

  for it in select * from public.purchase_invoice_items
    where purchase_invoice_id=p.id order by id loop
    v_net:=round(it.quantity*it.unit_cost,4)-it.discount;
    v_alloc:=case when v_sub>0 then round(p.discount*v_net/v_sub,4) else 0 end;
    v_cost:=v_net-v_alloc;
    v_unit:=round(v_cost/it.quantity,4);
    perform erp.apply_purchase_cost(it.variant_id,it.quantity,round(v_unit*v_rate,4));
    perform erp.stock_move(it.variant_id,it.warehouse_id,'PURCHASE_IN',it.quantity,
      v_unit,p.currency_id,'PURCHASE',p.id,it.id,now());
    update public.purchase_invoice_items set total_cost=v_net+it.tax_amount where id=it.id;
    v_inv:=v_inv+v_cost;
  end loop;

  v_lines:=jsonb_build_array(
    jsonb_build_object('acct',erp.gl('INVENTORY',p.branch_id),'cur',p.currency_id,
      'rate',v_rate,'d',v_inv,'desc','مشتريات مخزون'),
    jsonb_build_object('acct',erp.gl('TAX_INPUT',p.branch_id),'cur',p.currency_id,
      'rate',v_rate,'d',p.tax,'desc','ضريبة المشتريات'),
    jsonb_build_object('acct',erp.gl('AP_SUPPLIERS',p.branch_id),'party',v_party,
      'cur',p.currency_id,'rate',v_rate,'c',p.total_amount,'plug',true,
      'desc','ذمة مورد '||coalesce(p.invoice_number,p.id::text))
  );
  v_jid:=erp.post_journal(v_date,p.branch_id,
    'فاتورة شراء '||coalesce(p.invoice_number,p.id::text),'PURCHASE',p.id,v_lines);
  if p.total_amount>0 then
    perform erp.ledger_add(v_party,p.currency_id,'PURCHASE',0,p.total_amount,
      'PURCHASE',p.id,v_date::timestamptz);
  end if;
  update public.purchase_invoices
  set exchange_rate=v_rate,total_base=round(p.total_amount*v_rate,4),
      doc_status='POSTED',posted_at=now(),
      payment_status=case when p.total_amount=0 then 'PAID' else p.payment_status end
  where id=p.id;
  return jsonb_build_object('invoice_id',p.id,'invoice_number',p.invoice_number,
    'total_amount',p.total_amount,'total_base',round(p.total_amount*v_rate,4),
    'inventory_value',v_inv,'journal_id',v_jid);
end
$function$;

CREATE OR REPLACE FUNCTION erp.set_variant_cost_fx(p_variant bigint, p_cost numeric, p_currency bigint, p_reason text, p_fx_quote numeric, p_fx_side text, p_fx_reason text)
 RETURNS numeric
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_old numeric; v_old_avg numeric; v_new numeric; v_adj bigint;
  r record; v_amt numeric; v_lines jsonb;
  v_at timestamptz := now(); v_ref jsonb; v_quote numeric; v_side text; v_book numeric;
begin
  perform erp.require_perm(array['costs.manage']);
  if p_cost is null or p_cost < 0 then perform erp.raise_err('ERP22','INVALID_STATE','التكلفة غير صالحة'); end if;
  if p_reason is null or length(trim(p_reason)) = 0 then perform erp.raise_err('ERP22','INVALID_STATE','يجب كتابة سبب تعديل التكلفة'); end if;

  v_old     := public.resolve_cost(p_variant);
  v_old_avg := erp.variant_cost_base(p_variant);
  v_side := erp.fx_side('COST_PURCHASE');
  v_ref := erp.fx_quote(p_currency, v_side, v_at, null);
  v_quote := (v_ref->>'quote')::numeric;
  v_book := (erp.fx_quote(p_currency,'BOOK',v_at,null)->>'quote')::numeric;
  if upper(btrim(coalesce(p_fx_side,''))) = 'MANUAL' then
    perform erp.require_perm(array['fx.rate.manual']);
    if p_currency = erp.base_currency_id() or p_fx_quote is null
      or p_fx_quote <= 0 or p_fx_quote::text in ('NaN','Infinity','-Infinity')
      or coalesce(length(btrim(p_fx_reason)),0) not between 1 and 500
      or abs(p_fx_quote-v_quote)*100/v_quote > (v_ref->>'max_deviation_percent')::numeric then
      perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','Invalid manual cost quote');
    end if;
    v_side := 'MANUAL';
    v_quote := p_fx_quote;
    v_book := p_fx_quote;
  elsif p_fx_side is not null or p_fx_quote is not null or p_fx_reason is not null then
    if upper(btrim(coalesce(p_fx_side,''))) <> v_side
      or p_fx_quote is distinct from v_quote or p_fx_reason is not null then
      perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','Cost quote does not match approved policy');
    end if;
  end if;
  v_new := round(p_cost / v_book, 4);

  insert into public.variant_costs (variant_id, currency_id, average_cost)
  values (p_variant, erp.base_currency_id(), v_new)
  on conflict (variant_id) do update
     set currency_id = excluded.currency_id,
         average_cost = excluded.average_cost;

  insert into public.cost_adjustments (target_type, target_id, old_cost_base, new_cost_base, input_cost, input_currency_id, reason, fx_quote, fx_side, fx_rate_id, fx_at, fx_reason, fx_book_quote)
  values ('VARIANT', p_variant, v_old, v_new, p_cost, p_currency, p_reason, v_quote, v_side, (v_ref->>'rate_id')::bigint, v_at, p_fx_reason, v_book)
  returning id into v_adj;

  -- إعادة تقييم المخزون الموجود: فقط إن كان للمتغير متوسط سابق (وإلا لا قاعدة لحساب الفرق)
  if v_old_avg is not null and v_new <> v_old_avg then
    for r in
      select w.branch_id, sum(ib.quantity_on_hand) as qty
        from public.inventory_balances ib
        join public.warehouses w on w.id = ib.warehouse_id
       where ib.variant_id = p_variant and ib.quantity_on_hand > 0
       group by w.branch_id
    loop
      v_amt := round((v_new - v_old_avg) * r.qty, 4);
      continue when v_amt = 0;
      if v_amt > 0 then
        v_lines := jsonb_build_array(
          jsonb_build_object('acct', erp.gl('INVENTORY', r.branch_id), 'd', v_amt, 'desc', 'إعادة تقييم مخزون'),
          jsonb_build_object('acct', erp.gl('INVENTORY_ADJUSTMENT', r.branch_id), 'c', v_amt, 'desc', 'فرق إعادة تقييم', 'plug', true));
      else
        v_lines := jsonb_build_array(
          jsonb_build_object('acct', erp.gl('INVENTORY_ADJUSTMENT', r.branch_id), 'd', -v_amt, 'desc', 'فرق إعادة تقييم'),
          jsonb_build_object('acct', erp.gl('INVENTORY', r.branch_id), 'c', -v_amt, 'desc', 'إعادة تقييم مخزون', 'plug', true));
      end if;
      perform erp.post_journal(current_date, r.branch_id,
        'إعادة تقييم تكلفة متغير ' || p_variant || ' - ' || p_reason, 'COST_ADJUSTMENT', v_adj, v_lines);
    end loop;
  end if;

  return v_new;
end $function$;

create trigger trg_00_fx_rate_guard before insert or update of currency_id,exchange_rate,invoice_date,
  exchange_rate_reason,exchange_rate_reference,exchange_rate_reference_id,exchange_rate_set_by
on public.purchase_invoices for each row execute function erp.purchase_invoice_fx_guard();
create trigger trg_z_fx_snapshot before insert or update on public.purchase_invoices
for each row execute function erp.fx_snapshot_purchase();

alter table public.purchase_invoices drop constraint purchase_invoice_manual_fx_metadata_ck;
alter table public.purchase_invoices drop column fx_selection;
alter table public.purchase_invoices add constraint purchase_invoice_manual_fx_metadata_ck check (
  (exchange_rate_reason is null and exchange_rate_reference is null
    and exchange_rate_reference_id is null and exchange_rate_set_by is null)
  or (nullif(btrim(exchange_rate_reason),'') is not null and exchange_rate_reference > 0
    and exchange_rate_reference_id is not null and exchange_rate_set_by is not null));
alter table public.cost_adjustments drop constraint cost_adjustments_fx_snapshot_check;
alter table public.cost_adjustments drop column fx_manual_by, drop column fx_reference_quote;
alter table public.cost_adjustments add constraint cost_adjustments_fx_snapshot_check check (
  (fx_quote is null and fx_side is null and fx_rate_id is null and fx_at is null and fx_reason is null and fx_book_quote is null)
  or (fx_quote is not null and fx_book_quote is not null and fx_side is not null
    and fx_quote > 0 and fx_book_quote > 0 and fx_at is not null and fx_side in ('BUY','SELL','BOOK','MANUAL')
    and (fx_side <> 'MANUAL' or nullif(btrim(fx_reason),'') is not null)));

drop function erp.fx_select_operation_rate(jsonb,text,numeric,text);
drop function erp.fx_operation_rates(bigint,text,timestamptz,bigint);
