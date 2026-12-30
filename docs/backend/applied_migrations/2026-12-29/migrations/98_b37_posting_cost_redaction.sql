-- B-37: authorize/scope before reading posting document and redact cost-only metadata.
do $baseline$ begin
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.post_opening_stock(bigint,timestamp with time zone,jsonb)'::regprocedure)='e0f668a7d35e65e683e62fe1a089a53a', 'Unexpected baseline: post_opening_stock(bigint,timestamp with time zone,jsonb)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.post_purchase_invoice(bigint)'::regprocedure)='9c64800914f950790cbc1a605b9f6d9f', 'Unexpected baseline: post_purchase_invoice(bigint)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.post_sale(bigint)'::regprocedure)='da23a9c4a392abd28293cb6f1b10535b', 'Unexpected baseline: post_sale(bigint)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.post_stock_adjustment(bigint)'::regprocedure)='76278195524a877174933afb9cae5c10', 'Unexpected baseline: post_stock_adjustment(bigint)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.receive_transfer(bigint,jsonb)'::regprocedure)='e0cbd3a9a68801b6c18b18f22c788b59', 'Unexpected baseline: receive_transfer(bigint,jsonb)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.ship_transfer(bigint,jsonb)'::regprocedure)='64acdfa87b7fb410ee529d482ec8b580', 'Unexpected baseline: ship_transfer(bigint,jsonb)';
end $baseline$;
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
  perform erp.require_warehouse(p_warehouse);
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
  return jsonb_build_object('warehouse_id', p_warehouse, 'items', v_n, 'total_base', case when erp.has_permission('costs.view') or (auth.uid() is null and erp.is_service_context()) then v_total else null end, 'journal_id', v_jid);
end $function$;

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
  perform erp.require_perm(array['purchasing.post']);
  select d.* into p from public.purchase_invoices d where d.id=p_invoice_id
    and ((auth.uid() is null and erp.is_service_context()) or erp.can_access_branch(d.branch_id,true)) for update;
  if p.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Document unavailable in operating scope'); end if;
  if auth.uid() is not null and exists (select 1 from public.purchase_invoice_items i where i.purchase_invoice_id=p.id and not erp.can_access_warehouse(i.warehouse_id,true)) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Document contains an inaccessible warehouse');
  end if;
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
  if p.fx_quote is not null and round(1/p.fx_quote,8)=p.exchange_rate then
    v_rate:=1/p.fx_quote;
  elsif p.exchange_rate_set_by is not null then
    v_rate:=p.exchange_rate;
  else
    -- Pre-migration drafts still use the original validated multiplier.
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
    'inventory_value', case when erp.has_permission('costs.view') or (auth.uid() is null and erp.is_service_context()) then v_inv else null end,'journal_id',v_jid);
end
$function$;

CREATE OR REPLACE FUNCTION public.post_sale(p_sale_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  s public.sales; it record;
  v_base bigint := erp.base_currency_id(); v_rate numeric; v_date date; v_party bigint;
  v_gross numeric; v_net numeric; v_tax numeric; v_incl boolean;
  v_gross_sum numeric := 0; v_sub numeric := 0; v_item_disc numeric := 0; v_tax_incl numeric := 0; v_tax_excl numeric := 0;
  v_raw numeric; v_total numeric; v_round numeric;
  v_cost numeric; v_cost_cur bigint; v_unit_base numeric; v_cogs numeric := 0; v_missing int := 0;
  v_lines jsonb; v_jid bigint; v_b bigint; v_cap numeric;
begin
  perform erp.require_perm(array['sales.post']);
  select d.* into s from public.sales d where d.id=p_sale_id
    and ((auth.uid() is null and erp.is_service_context()) or erp.can_access_branch(d.branch_id,true)) for update;
  if s.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Document unavailable in operating scope'); end if;
  if auth.uid() is not null and exists (select 1 from public.sale_items i where i.sale_id=s.id and not erp.can_access_warehouse(i.warehouse_id,true)) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Document contains an inaccessible warehouse');
  end if;
  if s.doc_status <> 'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يمكن ترحيل فاتورة حالتها %s', s.doc_status));
  end if;
  if not exists (select 1 from public.sale_items where sale_id = s.id) then
    perform erp.raise_err('ERP22','INVALID_STATE','الفاتورة بلا بنود');
  end if;
  perform erp.assert_session_open(s.pos_session_id);
  if s.discount < 0 then perform erp.raise_err('ERP22','INVALID_STATE','خصم الفاتورة غير صالح'); end if;

  v_b := s.branch_id;
  v_rate := erp.resolve_rate(s.currency_id, s.exchange_rate, s.sale_date);
  v_date := erp.local_date(s.sale_date);
  select c.party_id into v_party from public.customers c where c.id = s.customer_id;
  perform erp.sys_begin();

  for it in
    select i.*, t.rate as t_rate, coalesce(t.is_inclusive, false) as t_incl
      from public.sale_items i left join public.tax_rates t on t.id = i.tax_rate_id
     where i.sale_id = s.id order by i.id
  loop
    v_gross := round(it.quantity * it.unit_price, 4);
    v_net := greatest(v_gross - it.discount, 0);
    if it.tax_rate_id is not null then
      v_incl := it.t_incl;
      v_tax := case when v_incl then round(v_net - v_net / (1 + it.t_rate / 100), 4) else round(v_net * it.t_rate / 100, 4) end;
    else
      v_incl := false; v_tax := it.tax_amount;
    end if;

    v_cost := it.unit_cost; v_cost_cur := it.unit_cost_currency_id;
    if v_cost is null then
      v_cost := erp.variant_cost_base(it.variant_id); v_cost_cur := v_base;
    end if;
    if v_cost is null then
      v_missing := v_missing + 1;
      if coalesce(erp.get_setting('REQUIRE_COST_ON_SALE', s.branch_id), 'N') = 'Y' then
        perform erp.raise_err('ERP22','INVALID_STATE','لا توجد تكلفة للصنف ولا يُسمح بالبيع بدونها', 'variant_id=' || it.variant_id);
      end if;
    else
      v_unit_base := case when v_cost_cur = v_base then v_cost else v_cost * erp.resolve_rate(v_cost_cur, null, s.sale_date) end;
      v_cogs := v_cogs + round(it.quantity * v_unit_base, 4);
    end if;

    update public.sale_items
       set tax_amount = v_tax,
           total_price = v_net + case when v_incl then 0 else v_tax end,
           unit_cost = v_cost,
           unit_cost_currency_id = case when v_cost is null then null else v_cost_cur end
     where id = it.id;

    perform erp.stock_move(it.variant_id, it.warehouse_id, 'SALE_OUT', it.quantity, v_cost, v_cost_cur,
                           'SALE', s.id, it.id, s.sale_date);

    v_gross_sum := v_gross_sum + v_gross;
    v_item_disc := v_item_disc + (v_gross - v_net);
    v_sub := v_sub + v_net;
    if v_incl then v_tax_incl := v_tax_incl + v_tax; else v_tax_excl := v_tax_excl + v_tax; end if;
  end loop;

  if s.discount > v_sub then perform erp.raise_err('ERP22','INVALID_STATE','خصم الفاتورة يتجاوز إجمالي البنود'); end if;

  -- سقف الخصم على الفاتورة كلها (خصومات البنود + خصم الفاتورة). المدير (discount.exceptional) بلا حدود
  if auth.uid() is not null and v_gross_sum > 0 and not erp.has_any_permission(array['discount.exceptional']) then
    v_cap := erp.discount_cap_percent(v_b);
    if v_cap is not null
       and (v_item_disc + s.discount) > round(v_cap / 100 * v_gross_sum, 4) + erp.rounding_tolerance(s.currency_id) then
      perform erp.raise_err('ERP26','DISCOUNT_CAP_EXCEEDED',
        format('إجمالي خصم الفاتورة يتجاوز السقف المسموح (%s%% من قيمة الفاتورة)', trim_scale(v_cap)),
        format('discount=%s;gross=%s;cap_percent=%s', v_item_disc + s.discount, v_gross_sum, v_cap));
    end if;
  end if;

  v_raw := v_sub - s.discount + v_tax_excl;
  v_total := erp.round_currency(v_raw, s.currency_id);
  v_round := v_total - v_raw;

  v_lines := jsonb_build_array(
    jsonb_build_object('acct', erp.gl('AR_CUSTOMERS', v_b), 'party', v_party, 'cur', s.currency_id, 'rate', v_rate, 'd', v_total, 'plug', true, 'desc', 'ذمة فاتورة ' || s.invoice_number),
    jsonb_build_object('acct', erp.gl('SALES_DISCOUNT', v_b), 'cur', s.currency_id, 'rate', v_rate, 'd', v_item_disc + s.discount, 'desc', 'خصومات المبيعات'),
    jsonb_build_object('acct', erp.gl('SALES_REVENUE', v_b), 'cur', s.currency_id, 'rate', v_rate, 'c', v_gross_sum - v_tax_incl, 'desc', 'إيراد المبيعات'),
    jsonb_build_object('acct', erp.gl('TAX_OUTPUT', v_b), 'cur', s.currency_id, 'rate', v_rate, 'c', v_tax_incl + v_tax_excl, 'desc', 'ضريبة المبيعات'),
    jsonb_build_object('acct', erp.gl('ROUNDING_DIFF', v_b), 'cur', s.currency_id, 'rate', v_rate,
                       'd', greatest(-v_round, 0), 'c', greatest(v_round, 0), 'desc', 'فرق التقريب'),
    jsonb_build_object('acct', erp.gl('COGS', v_b), 'd', v_cogs, 'desc', 'تكلفة البضاعة المباعة'),
    jsonb_build_object('acct', erp.gl('INVENTORY', v_b), 'c', v_cogs, 'desc', 'إخراج مخزون')
  );
  v_jid := erp.post_journal(v_date, v_b, 'فاتورة بيع ' || s.invoice_number, 'SALE', s.id, v_lines);

  if v_total > 0 then
    perform erp.ledger_add(v_party, s.currency_id, 'SALE', v_total, 0, 'SALE', s.id, s.sale_date);
  end if;

  update public.sales
     set exchange_rate = v_rate, subtotal = v_sub, tax = v_tax_incl + v_tax_excl, rounding_amount = v_round,
         total_amount = v_total, total_base = round(v_total * v_rate, 4),
         doc_status = 'POSTED', posted_at = now(),
         payment_status = case when v_total = 0 then 'PAID' else 'UNPAID' end
   where id = s.id;

  return jsonb_build_object('sale_id', s.id, 'invoice_number', s.invoice_number, 'subtotal', v_sub, 'tax', v_tax_incl + v_tax_excl,
    'rounding_amount', v_round, 'total_amount', v_total, 'total_base', round(v_total * v_rate, 4),
    'cogs_base', case when erp.has_permission('costs.view') or (auth.uid() is null and erp.is_service_context()) then v_cogs else null end, 'items_without_cost', case when erp.has_permission('costs.view') or (auth.uid() is null and erp.is_service_context()) then v_missing else null end, 'journal_id', v_jid);
end $function$;

CREATE OR REPLACE FUNCTION public.post_stock_adjustment(p_adjustment_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  a public.stock_adjustments; w public.warehouses; i record;
  v_base bigint := erp.base_currency_id(); v_cost numeric; v_val numeric;
  v_gain numeric := 0; v_loss numeric := 0; v_moves int := 0; v_jid bigint; v_lines jsonb; v_changed jsonb;
begin
  perform erp.require_perm(array['inventory.adjust']);
  select d.* into a from public.stock_adjustments d where d.id=p_adjustment_id
    and ((auth.uid() is null and erp.is_service_context()) or erp.can_access_warehouse(d.warehouse_id,true)) for update;
  if a.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Document unavailable in operating scope'); end if;
  if a.status <> 'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يمكن ترحيل تسوية جرد حالتها %s', a.status));
  end if;
  select * into w from public.warehouses where id = a.warehouse_id;
  if w.id is null or not w.is_active then
    perform erp.raise_err('ERP22','INVALID_STATE','المستودع غير موجود أو غير فعّال');
  end if;
  if not exists (select 1 from public.stock_adjustment_items where stock_adjustment_id = a.id) then
    perform erp.raise_err('ERP22','INVALID_STATE','تسوية الجرد بلا بنود');
  end if;
  perform erp.assert_period_open(erp.local_date(a.adjustment_date));

  -- Lock children and balance keys in deterministic order. An absent key
  -- is materialized at zero so concurrent stock_move upserts cannot race
  -- between the check and the posting. Failure rolls back these inserts.
  perform 1 from public.stock_adjustment_items
    where stock_adjustment_id = a.id order by variant_id for update;
  for i in select variant_id from public.stock_adjustment_items
    where stock_adjustment_id = a.id order by variant_id
  loop
    insert into public.inventory_balances(warehouse_id,variant_id,quantity_on_hand)
      values(a.warehouse_id,i.variant_id,0)
      on conflict (variant_id,warehouse_id) do nothing;
    perform 1 from public.inventory_balances
      where warehouse_id = a.warehouse_id and variant_id = i.variant_id for update;
  end loop;
  select jsonb_agg(si.variant_id order by si.variant_id) into v_changed
    from public.stock_adjustment_items si
    join public.inventory_balances b on b.variant_id = si.variant_id and b.warehouse_id = a.warehouse_id
    where si.stock_adjustment_id = a.id and b.quantity_on_hand <> si.system_quantity;
  if v_changed is not null then
    raise exception using message = 'STOCK_CHANGED', detail = jsonb_build_object('variant_ids',v_changed)::text;
  end if;

  perform erp.sys_begin();

  for i in select * from public.stock_adjustment_items
            where stock_adjustment_id = a.id and difference_quantity <> 0 order by id
  loop
    v_cost := coalesce(i.unit_cost, erp.variant_cost_base(i.variant_id));
    if v_cost is null then
      perform erp.raise_err('ERP22','INVALID_STATE','لا توجد تكلفة لتقييم فرق الجرد: حدّد unit_cost في البند',
        format('item_id=%s;variant_id=%s', i.id, i.variant_id));
    end if;
    v_val := round(abs(i.difference_quantity) * v_cost, 4);
    if i.difference_quantity > 0 then
      perform erp.stock_move(i.variant_id, a.warehouse_id, 'ADJUSTMENT_IN', i.difference_quantity, v_cost, v_base,
                             'STOCK_ADJ', a.id, i.id, a.adjustment_date);
      v_gain := v_gain + v_val;
    else
      perform erp.stock_move(i.variant_id, a.warehouse_id, 'ADJUSTMENT_OUT', -i.difference_quantity, v_cost, v_base,
                             'STOCK_ADJ', a.id, i.id, a.adjustment_date);
      v_loss := v_loss + v_val;
    end if;
    v_moves := v_moves + 1;
  end loop;

  if v_moves = 0 then
    perform erp.raise_err('ERP22','INVALID_STATE','لا توجد فروقات في بنود الجرد لترحيلها (ألغِ المستند بدلاً من ترحيله)');
  end if;
  if v_gain + v_loss = 0 then
    perform erp.raise_err('ERP22','INVALID_STATE','قيمة فروقات الجرد صفر: تعذّر توليد القيد');
  end if;

  v_lines := jsonb_build_array(
    jsonb_build_object('acct', erp.gl('INVENTORY', w.branch_id),            'd', v_gain, 'desc', 'زيادة جرد'),
    jsonb_build_object('acct', erp.gl('INVENTORY_ADJUSTMENT', w.branch_id), 'c', v_gain, 'desc', 'زيادة جرد'),
    jsonb_build_object('acct', erp.gl('INVENTORY_ADJUSTMENT', w.branch_id), 'd', v_loss, 'desc', 'نقص جرد'),
    jsonb_build_object('acct', erp.gl('INVENTORY', w.branch_id),            'c', v_loss, 'desc', 'نقص جرد'));
  v_jid := erp.post_journal(erp.local_date(a.adjustment_date), w.branch_id, 'تسوية جرد ' || a.adjustment_number,
                            'STOCK_ADJ', a.id, v_lines);

  update public.stock_adjustments set status = 'POSTED', posted_at = now() where id = a.id;
  return jsonb_build_object('adjustment_id', a.id, 'movements', v_moves, 'gain_base', case when erp.has_permission('costs.view') or (auth.uid() is null and erp.is_service_context()) then v_gain else null end, 'loss_base', case when erp.has_permission('costs.view') or (auth.uid() is null and erp.is_service_context()) then v_loss else null end, 'journal_id', v_jid);
end $function$;

CREATE OR REPLACE FUNCTION public.receive_transfer(p_transfer_id bigint, p_items jsonb DEFAULT NULL::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  t public.stock_transfers; i record; e jsonb; v_rec numeric; v_dmg numeric; v_mis numeric; v_cost numeric;
  v_val_rec numeric := 0; v_val_loss numeric := 0; v_branch bigint; v_dmg_wh bigint; v_jid bigint; v_lines jsonb;
  v_base bigint := erp.base_currency_id();
begin
  perform erp.require_perm(array['inventory.transfer']);
  select d.* into t from public.stock_transfers d where d.id=p_transfer_id
    and ((auth.uid() is null and erp.is_service_context()) or erp.can_access_warehouse(d.to_warehouse_id,true)) for update;
  if t.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Document unavailable in operating scope'); end if;
  if t.status <> 'IN_TRANSIT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يُستلم تحويل حالته %s (يلزم IN_TRANSIT)', t.status));
  end if;
  select w.branch_id into v_branch from public.warehouses w where w.id = t.to_warehouse_id;
  perform erp.sys_begin();

  for i in select * from public.stock_transfer_items where stock_transfer_id = t.id and quantity_shipped > 0 order by id loop
    select x into e from jsonb_array_elements(coalesce(p_items, '[]'::jsonb)) x where (x ->> 'item_id')::bigint = i.id limit 1;
    v_rec := (e ->> 'quantity_received')::numeric;
    v_dmg := coalesce((e ->> 'quantity_damaged')::numeric, 0);
    v_mis := (e ->> 'quantity_missing')::numeric;
    if v_rec is null and v_mis is null then v_rec := i.quantity_shipped - v_dmg; v_mis := 0;
    elsif v_rec is null then v_rec := i.quantity_shipped - v_dmg - v_mis;
    elsif v_mis is null then v_mis := i.quantity_shipped - v_rec - v_dmg;
    end if;
    if v_rec < 0 or v_dmg < 0 or v_mis < 0 or v_rec + v_dmg + v_mis <> i.quantity_shipped then
      perform erp.raise_err('ERP22','INVALID_STATE','المستلم + التالف + المفقود يجب أن يساوي المشحون',
        format('item_id=%s;shipped=%s;received=%s;damaged=%s;missing=%s', i.id, i.quantity_shipped, v_rec, v_dmg, v_mis));
    end if;
    v_cost := coalesce(i.unit_cost, 0);

    perform erp.stock_move(i.variant_id, t.to_warehouse_id, 'TRANSFER_IN', v_rec, i.unit_cost, v_base, 'TRANSFER', t.id, i.id, now());
    if v_dmg > 0 then
      if v_dmg_wh is null then
        -- صارم: مستودع التالف يجب أن يتبع الفرع المستلم نفسه (عزل الفروع) — لا رجوع إلى فرع آخر
        select w.id into v_dmg_wh from public.warehouses w
         where w.warehouse_type = 'DAMAGED' and w.is_active and w.branch_id = v_branch
         order by w.id limit 1;
        if v_dmg_wh is null then
          perform erp.raise_err('ERP22','INVALID_STATE',
            'لا يوجد مستودع تالف فعّال في الفرع المستلم؛ أنشئ مستودعاً تالفاً للفرع ثم أعد الاستلام',
            format('branch_id=%s', v_branch));
        end if;
      end if;
      perform erp.stock_move(i.variant_id, v_dmg_wh, 'TRANSFER_IN', v_dmg, 0, v_base, 'TRANSFER', t.id, i.id, now(), 'تالف عند الاستلام');
    end if;

    update public.stock_transfer_items set quantity_received = v_rec, quantity_damaged = v_dmg, quantity_missing = v_mis where id = i.id;
    v_val_rec := v_val_rec + round(v_rec * v_cost, 4);
    v_val_loss := v_val_loss + round((v_dmg + v_mis) * v_cost, 4);
  end loop;

  if v_val_rec + v_val_loss > 0 then
    v_lines := jsonb_build_array(
      jsonb_build_object('acct', erp.gl('INVENTORY', v_branch), 'd', v_val_rec, 'desc', 'استلام تحويل'),
      jsonb_build_object('acct', erp.gl('INVENTORY_ADJUSTMENT', v_branch), 'd', v_val_loss, 'desc', 'تالف/مفقود في التحويل'),
      jsonb_build_object('acct', erp.gl('INVENTORY_IN_TRANSIT', v_branch), 'c', v_val_rec + v_val_loss, 'desc', 'إقفال بضاعة قيد النقل'));
    v_jid := erp.post_journal(erp.local_date(), v_branch, 'استلام تحويل ' || t.transfer_number, 'TRANSFER_RECEIVE', t.id, v_lines);
  end if;
  update public.stock_transfers set status = 'RECEIVED' where id = t.id;
  return jsonb_build_object('transfer_id', t.id, 'transfer_number', t.transfer_number, 'status', 'RECEIVED',
                            'received_value_base', case when erp.has_permission('costs.view') or (auth.uid() is null and erp.is_service_context()) then v_val_rec else null end, 'loss_value_base', case when erp.has_permission('costs.view') or (auth.uid() is null and erp.is_service_context()) then v_val_loss else null end, 'journal_id', v_jid);
end $function$;

CREATE OR REPLACE FUNCTION public.ship_transfer(p_transfer_id bigint, p_items jsonb DEFAULT NULL::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  t public.stock_transfers; i record; e jsonb; v_ship numeric; v_cost numeric; v_val numeric := 0; v_total_qty numeric := 0;
  v_branch bigint; v_jid bigint; v_lines jsonb;
begin
  perform erp.require_perm(array['inventory.transfer']);
  select d.* into t from public.stock_transfers d where d.id=p_transfer_id
    and ((auth.uid() is null and erp.is_service_context()) or erp.can_access_warehouse(d.from_warehouse_id,true)) for update;
  if t.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Document unavailable in operating scope'); end if;
  if t.status <> 'APPROVED' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يُشحن تحويل حالته %s (يلزم APPROVED)', t.status));
  end if;
  select w.branch_id into v_branch from public.warehouses w where w.id = t.from_warehouse_id;
  perform erp.sys_begin();

  for i in select * from public.stock_transfer_items where stock_transfer_id = t.id order by id loop
    select x into e from jsonb_array_elements(coalesce(p_items, '[]'::jsonb)) x where (x ->> 'item_id')::bigint = i.id limit 1;
    v_ship := coalesce((e ->> 'quantity_shipped')::numeric, i.quantity_requested);
    if v_ship < 0 or v_ship > i.quantity_requested then
      perform erp.raise_err('ERP22','INVALID_STATE','الكمية المشحونة تتجاوز المطلوب', format('item_id=%s;requested=%s;shipped=%s', i.id, i.quantity_requested, v_ship));
    end if;
    v_cost := erp.variant_cost_base(i.variant_id);
    update public.stock_transfer_items set quantity_shipped = v_ship, unit_cost = v_cost where id = i.id;
    perform erp.stock_move(i.variant_id, t.from_warehouse_id, 'TRANSFER_OUT', v_ship, v_cost, erp.base_currency_id(),
                           'TRANSFER', t.id, i.id, now());
    v_total_qty := v_total_qty + v_ship;
    v_val := v_val + round(v_ship * coalesce(v_cost, 0), 4);
  end loop;
  if v_total_qty = 0 then perform erp.raise_err('ERP22','INVALID_STATE','لا توجد كميات للشحن'); end if;

  if v_val > 0 then
    v_lines := jsonb_build_array(
      jsonb_build_object('acct', erp.gl('INVENTORY_IN_TRANSIT', v_branch), 'd', v_val, 'desc', 'بضاعة قيد النقل'),
      jsonb_build_object('acct', erp.gl('INVENTORY', v_branch), 'c', v_val, 'desc', 'إخراج مخزون للتحويل'));
    v_jid := erp.post_journal(erp.local_date(), v_branch, 'شحن تحويل ' || t.transfer_number, 'TRANSFER_SHIP', t.id, v_lines);
  end if;
  update public.stock_transfers set status = 'IN_TRANSIT' where id = t.id;
  return jsonb_build_object('transfer_id', t.id, 'transfer_number', t.transfer_number, 'status', 'IN_TRANSIT',
                            'shipped_value_base', case when erp.has_permission('costs.view') or (auth.uid() is null and erp.is_service_context()) then v_val else null end, 'journal_id', v_jid);
end $function$;
notify pgrst, 'reload schema';
