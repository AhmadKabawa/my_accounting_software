-- Test project mgtkjmkaydqrugvhplci only. Prerequisite: FX-66.
-- Every document created below belongs to this transaction.
begin;

create function pg_temp.fx_assert_posted_journal(p_type text,p_document bigint)
returns bigint language plpgsql as $$
declare
  v_id bigint;
  v_debit numeric;
  v_credit numeric;
begin
  select e.id into strict v_id
  from public.journal_entries e
  where e.source_type=p_type and e.source_id=p_document and e.reversal_of_id is null;
  select sum(debit_base),sum(credit_base) into v_debit,v_credit
  from public.journal_entry_lines where journal_entry_id=v_id;
  if v_debit is null or v_debit<=0 or v_debit is distinct from v_credit then
    raise exception 'Unbalanced or empty % journal for %: % / %',
      p_type,p_document,v_debit,v_credit;
  end if;
  return v_id;
end $$;

create function pg_temp.fx_assert_reversed_journal(p_type text,p_document bigint,p_reversal bigint)
returns void language plpgsql as $$
declare
  v_original bigint:=pg_temp.fx_assert_posted_journal(p_type,p_document);
  v_debit numeric;
  v_credit numeric;
begin
  if not exists(
    select 1 from public.journal_entries
    where id=p_reversal and source_type=p_type and source_id=p_document
      and reversal_of_id=v_original and status='POSTED'
  ) then
    raise exception 'Missing linked reversal journal for % %',p_type,p_document;
  end if;
  select sum(debit_base),sum(credit_base) into v_debit,v_credit
  from public.journal_entry_lines where journal_entry_id=p_reversal;
  if v_debit is null or v_debit<=0 or v_debit is distinct from v_credit then
    raise exception 'Unbalanced or empty reversal journal for % %',p_type,p_document;
  end if;
  if exists(
    (select gl_account_id,party_id,currency_id,debit,credit,debit_base,credit_base
     from public.journal_entry_lines where journal_entry_id=v_original
     except all
     select gl_account_id,party_id,currency_id,credit,debit,credit_base,debit_base
     from public.journal_entry_lines where journal_entry_id=p_reversal)
    union all
    (select gl_account_id,party_id,currency_id,credit,debit,credit_base,debit_base
     from public.journal_entry_lines where journal_entry_id=p_reversal
     except all
     select gl_account_id,party_id,currency_id,debit,credit,debit_base,credit_base
     from public.journal_entry_lines where journal_entry_id=v_original)
  ) then
    raise exception 'Reversal lines do not mirror the original journal for % %',p_type,p_document;
  end if;
end $$;

do $test$
declare
  v_actor uuid;
  v_branch bigint;
  v_warehouse bigint;
  v_account bigint;
  v_local_account bigint;
  v_variant bigint;
  v_supplier bigint;
  v_party bigint;
  v_customer bigint;
  v_customer_party bigint;
  v_expense_category bigint;
  v_usd bigint:=erp.base_currency_id();
  v_syp bigint;
  v_at timestamptz:=clock_timestamp();
  v_date date;
  v_fixture record;
  v_invoice bigint;
  v_invoice_item bigint;
  v_purchase_return bigint;
  v_sale bigint;
  v_sale_item bigint;
  v_sales_return bigint;
  v_expense bigint;
  v_expense_reverse bigint;
  v_payment bigint;
  v_payment_line bigint;
  v_advance bigint;
  v_application bigint;
  v_reverse bigint;
  v_journal bigint;
  v_document_due numeric;
  v_document_paid numeric;
  v_document_currency bigint;
  v_rate numeric;
  v_gain numeric;
  v_key text:='FX-'||replace(gen_random_uuid()::text,'-','');
  v_applied jsonb;
  v_reversed jsonb;
  v_invoice_28 jsonb;
begin
  select id into strict v_syp from public.currencies where code='SYP' and is_active;
  select to_jsonb(p) into v_invoice_28 from public.purchase_invoices p where id=28;

  for v_actor in
    select u.id from public.users u join auth.users a on a.id=u.id
    where u.is_active order by u.id
  loop
    perform set_config('request.jwt.claim.sub',v_actor::text,true);
    perform set_config('request.jwt.claims',jsonb_build_object('sub',v_actor,'role','authenticated')::text,true);
    continue when not (
      erp.has_permission('purchasing.create') and erp.has_permission('purchasing.post')
      and erp.has_permission('purchasing.return') and erp.has_permission('finance.payments')
      and erp.has_permission('payment.cancel') and erp.has_permission('finance.expenses')
      and erp.has_permission('finance.manage') and erp.has_permission('accounting.post')
      and erp.has_permission('fx.rate.manual') and erp.has_permission('fx.rate.manage')
      and erp.has_permission('sales.create') and erp.has_permission('sales.post')
      and erp.has_permission('sales.return') and erp.has_permission('parties.manage')
    );
    select f.branch_id,w.id,f.id,l.id into v_branch,v_warehouse,v_account,v_local_account
    from public.financial_accounts f
    join public.warehouses w on w.branch_id=f.branch_id
    join public.financial_accounts l on l.branch_id=f.branch_id
    where f.currency_id=v_usd and f.is_active and f.gl_account_id is not null
      and l.currency_id=v_syp and l.is_active and l.gl_account_id is not null
      and w.is_active and w.is_sellable and w.warehouse_type='GENERAL'
      and erp.can_access_branch(f.branch_id,true)
    order by f.id,w.id,l.id limit 1;
    exit when found;
  end loop;

  select id into v_variant from public.product_variants where is_active order by id limit 1;
  select id into v_expense_category from public.expense_categories
  where is_active and gl_account_id is not null order by id limit 1;
  if v_account is null or v_variant is null or v_expense_category is null then
    raise exception 'Posting fixture requires an eligible operator, USD and SYP accounts, a sellable warehouse, an active variant and an expense category';
  end if;

  insert into public.parties(party_type,code,name) values('COMPANY',v_key,'FX test supplier')
  returning id into v_party;
  insert into public.suppliers(party_id,supplier_code,default_currency_id)
  values(v_party,v_key,v_syp) returning id into v_supplier;
  insert into public.parties(party_type,code,name) values('PERSON',v_key||'-C','FX test customer')
  returning id into v_customer_party;
  insert into public.customers(party_id,customer_code)
  values(v_customer_party,v_key||'-C') returning id into v_customer;

  v_date:=(v_at at time zone
    coalesce(nullif(erp.get_setting('TIMEZONE',v_branch,v_actor),''),'UTC'))::date;
  insert into public.exchange_rates(from_currency_id,to_currency_id,rate,buy_quote,
    book_quote,sell_quote,rate_date,is_approved,source,note)
  values (v_usd,v_syp,152,150,152,155,v_at,true,'manual','FX purchase and payment acceptance');

  for v_fixture in select * from (values
    (1550::numeric,152::numeric,false,0::numeric),
    (3100::numeric,153::numeric,true,1550::numeric)
  ) as fixtures(invoice_total,valuation_quote,manual_rate,remaining)
  loop
    insert into public.purchase_invoices(supplier_id,branch_id,currency_id,invoice_date,
      subtotal,total_amount,exchange_rate,exchange_rate_reason)
    values (v_supplier,v_branch,v_syp,v_date,v_fixture.invoice_total,v_fixture.invoice_total,
      case when v_fixture.manual_rate then 1/v_fixture.valuation_quote end,
      case when v_fixture.manual_rate then 'FX acceptance manual quote' end)
    returning id into v_invoice;

    insert into public.purchase_invoice_items(purchase_invoice_id,variant_id,warehouse_id,
      quantity,unit_cost,total_cost)
    values (v_invoice,v_variant,v_warehouse,1,v_fixture.invoice_total,v_fixture.invoice_total)
    returning id into v_invoice_item;

    perform public.post_purchase_invoice(v_invoice);
    perform pg_temp.fx_assert_posted_journal('PURCHASE',v_invoice);
    if not exists(
      select 1 from public.purchase_invoices p
      where p.id=v_invoice and p.doc_status='POSTED'
        and p.total_base=round(v_fixture.invoice_total/v_fixture.valuation_quote,4)
        and round(p.fx_quote,2)=v_fixture.valuation_quote
        and (p.exchange_rate_set_by is not null)=v_fixture.manual_rate
    ) then
      raise exception 'Purchase % did not retain the valuation actually posted',v_invoice;
    end if;

    insert into public.payments(branch_id,party_id,payment_type,payment_date,notes)
    values (v_branch,v_party,'SUPPLIER_PAYMENT',v_at,'FX acceptance supplier payment')
    returning id into v_payment;
    insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,
      direction,line_type)
    values (v_payment,v_account,v_usd,10,'OUT','PAYMENT')
    returning id into v_payment_line;
    insert into public.payment_allocations(payment_id,payment_line_id,party_id,purchase_invoice_id,
      debt_currency_id,source_currency_id,settled_amount,source_amount,allocation_type)
    values (v_payment,v_payment_line,v_party,v_invoice,v_syp,v_usd,1550,10,'DEBT')
    returning exchange_rate into v_rate;
    if v_rate is distinct from 155::numeric then
      raise exception 'Supplier payment did not use the SELL quote';
    end if;

    perform public.post_payment(v_payment);
    v_journal:=pg_temp.fx_assert_posted_journal('PAYMENT',v_payment);
    select sum(l.credit_base) into v_gain from public.journal_entry_lines l
    where l.journal_entry_id=v_journal and l.gl_account_id=erp.gl('FX_GAIN',v_branch);
    if v_gain is distinct from round(1550/v_fixture.valuation_quote,4)-10 then
      raise exception 'Incorrect realized FX gain on payment %: %',v_payment,v_gain;
    end if;
    select o_due,o_paid,o_cur into v_document_due,v_document_paid,v_document_currency
    from erp.doc_due_paid('PURCHASE',v_invoice);
    if v_document_currency is distinct from v_syp
      or (v_document_due-v_document_paid) is distinct from v_fixture.remaining then
      raise exception 'Unexpected purchase balance after payment %',v_payment;
    end if;

    v_reversed:= public.reverse_payment(v_payment,'FX acceptance reversal');
    select id into strict v_reverse from public.payments
    where reversal_of_payment_id=v_payment and status='POSTED';
    if v_reverse is distinct from (v_reversed->>'reversal_payment_id')::bigint then
    raise exception 'Payment reversal ID differs from the RPC response';
  end if;
  perform pg_temp.fx_assert_reversed_journal('PAYMENT',v_payment,(v_reversed->>'reversal_journal_id')::bigint);
    select o_due,o_paid into v_document_due,v_document_paid
    from erp.doc_due_paid('PURCHASE',v_invoice);
    if (v_document_due-v_document_paid) is distinct from v_fixture.invoice_total then
      raise exception 'Purchase balance did not recover after reversing payment %',v_payment;
    end if;

    if not v_fixture.manual_rate then
      insert into public.purchase_returns(return_number,purchase_invoice_id,supplier_id,
        branch_id,warehouse_id,currency_id,return_date)
      values (v_key||'-PR',v_invoice,v_supplier,v_branch,v_warehouse,v_syp,v_at)
      returning id into v_purchase_return;
      insert into public.purchase_return_items(purchase_return_id,purchase_invoice_item_id,
        variant_id,quantity,unit_cost,total_cost)
      values(v_purchase_return,v_invoice_item,v_variant,1,v_fixture.invoice_total,v_fixture.invoice_total);
      perform public.post_purchase_return(v_purchase_return);
      perform pg_temp.fx_assert_posted_journal('PURCHASE_RETURN',v_purchase_return);
      if not exists(
        select 1 from public.purchase_returns where id=v_purchase_return
          and status='POSTED' and fx_quote=152
      ) then
        raise exception 'Purchase return did not preserve the source quote';
      end if;
    end if;
  end loop;

  insert into public.payments(branch_id,party_id,payment_type,payment_date)
  values(v_branch,v_party,'SUPPLIER_PAYMENT',v_at) returning id into v_advance;
  insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,direction,line_type)
  values(v_advance,v_local_account,v_syp,150,'OUT','PAYMENT') returning id into v_payment_line;
  insert into public.payment_allocations(payment_id,payment_line_id,party_id,
    debt_currency_id,source_currency_id,settled_amount,source_amount,allocation_type)
  values(v_advance,v_payment_line,v_party,v_syp,v_syp,150,150,'ADVANCE');
  perform public.post_payment(v_advance);
  perform pg_temp.fx_assert_posted_journal('PAYMENT',v_advance);
  v_applied:=public.apply_advance(v_party,v_syp,
    jsonb_build_array(jsonb_build_object('purchase_invoice_id',v_invoice,'amount',150)),v_date);
  v_application:=(v_applied->>'payment_id')::bigint;
  perform pg_temp.fx_assert_posted_journal('PAYMENT',v_application);
  select o_due,o_paid into v_document_due,v_document_paid from erp.doc_due_paid('PURCHASE',v_invoice);
  if (v_document_due-v_document_paid) is distinct from 2950::numeric
     or (v_applied->>'remaining_advance_balance')::numeric is distinct from 0::numeric then
    raise exception 'Supplier advance application did not consume the advance and reduce the invoice balance';
  end if;
  v_reversed:= public.reverse_payment(v_application,'FX acceptance advance application reversal');
  select id into strict v_reverse from public.payments
  where reversal_of_payment_id=v_application and status='POSTED';
  if v_reverse is distinct from (v_reversed->>'reversal_payment_id')::bigint then
    raise exception 'Payment reversal ID differs from the RPC response';
  end if;
  perform pg_temp.fx_assert_reversed_journal('PAYMENT',v_application,(v_reversed->>'reversal_journal_id')::bigint);
  select o_due,o_paid into v_document_due,v_document_paid from erp.doc_due_paid('PURCHASE',v_invoice);
  if (v_document_due-v_document_paid) is distinct from 3100::numeric then
    raise exception 'Purchase balance did not recover after reversing the advance application';
  end if;
  v_reversed:= public.reverse_payment(v_advance,'FX acceptance advance reversal');
  select id into strict v_reverse from public.payments
  where reversal_of_payment_id=v_advance and status='POSTED';
  if v_reverse is distinct from (v_reversed->>'reversal_payment_id')::bigint then
    raise exception 'Payment reversal ID differs from the RPC response';
  end if;
  perform pg_temp.fx_assert_reversed_journal('PAYMENT',v_advance,(v_reversed->>'reversal_journal_id')::bigint);

  insert into public.sales(branch_id,customer_id,channel,invoice_number,sale_date,
    currency_id,subtotal,total_amount)
  values(v_branch,v_customer,'ONLINE',v_key||'-S',v_at,v_syp,1550,1550)
  returning id into v_sale;
  insert into public.sale_items(sale_id,variant_id,warehouse_id,quantity,list_price,
    list_price_currency_id,unit_price,total_price)
  values(v_sale,v_variant,v_warehouse,1,10,v_usd,1550,1550)
  returning id into v_sale_item;
  perform public.post_sale(v_sale);
  v_journal:=pg_temp.fx_assert_posted_journal('SALE',v_sale);
  if not exists(select 1 from public.sales where id=v_sale and doc_status='POSTED'
      and round(total_base,2)=10.20 and fx_quote=155)
    or not exists(select 1 from public.journal_entry_lines where journal_entry_id=v_journal
      and gl_account_id=erp.gl('SALES_REVENUE',v_branch) and round(credit_base,2)=10.20) then
    raise exception 'Sale did not post 1550 SYP at a book value of 10.20 USD';
  end if;

  insert into public.payments(branch_id,party_id,payment_type,payment_date)
  values(v_branch,v_customer_party,'CUSTOMER_RECEIPT',v_at) returning id into v_payment;
  insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,direction,line_type)
  values(v_payment,v_account,v_usd,10,'IN','PAYMENT') returning id into v_payment_line;
  insert into public.payment_allocations(payment_id,payment_line_id,party_id,sale_id,
    debt_currency_id,source_currency_id,settled_amount,source_amount,allocation_type)
  values(v_payment,v_payment_line,v_customer_party,v_sale,v_syp,v_usd,1500,10,'DEBT');
  perform public.post_payment(v_payment);
  v_journal:=pg_temp.fx_assert_posted_journal('PAYMENT',v_payment);
  select o_due,o_paid into v_document_due,v_document_paid from erp.doc_due_paid('SALE',v_sale);
  if (v_document_due-v_document_paid) is distinct from 50::numeric
    or not exists(select 1 from public.journal_entry_lines where journal_entry_id=v_journal
      and gl_account_id=erp.gl('FX_GAIN',v_branch) and round(credit_base,2)=0.13) then
    raise exception 'Customer receipt did not leave 50 SYP and recognize a gain of 0.13 USD';
  end if;
  v_reversed:= public.reverse_payment(v_payment,'FX acceptance customer receipt reversal');
  select id into strict v_reverse from public.payments
  where reversal_of_payment_id=v_payment and status='POSTED';
  if v_reverse is distinct from (v_reversed->>'reversal_payment_id')::bigint then
    raise exception 'Payment reversal ID differs from the RPC response';
  end if;
  perform pg_temp.fx_assert_reversed_journal('PAYMENT',v_payment,(v_reversed->>'reversal_journal_id')::bigint);

  insert into public.sales_returns(return_number,sale_id,customer_id,branch_id,warehouse_id,
    currency_id,return_date)
  values(v_key||'-SR',v_sale,v_customer,v_branch,v_warehouse,v_syp,v_at)
  returning id into v_sales_return;
  insert into public.sales_return_items(sales_return_id,sale_item_id,variant_id,quantity,
    unit_refund_price,total_refund)
  values(v_sales_return,v_sale_item,v_variant,1,1550,1550);
  perform public.post_sales_return(v_sales_return);
  perform pg_temp.fx_assert_posted_journal('SALES_RETURN',v_sales_return);
  if not exists(select 1 from public.sales_returns
    where id=v_sales_return and status='POSTED' and fx_quote=155) then
    raise exception 'Sale return did not preserve the source quote';
  end if;

  insert into public.expenses(branch_id,expense_category_id,amount,currency_id,
    financial_account_id,status,expense_date)
  values(v_branch,v_expense_category,152,v_syp,v_local_account,'DRAFT',v_at)
  returning id into v_expense;
  perform public.post_expense(v_expense);
  perform pg_temp.fx_assert_posted_journal('EXPENSE',v_expense);
  if not exists(select 1 from public.expenses where id=v_expense and status='POSTED'
    and round(amount_base,2)=1 and fx_quote=152) then
    raise exception 'Expense did not post at the book quote';
  end if;
  v_reversed:=public.reverse_expense(v_expense,'FX acceptance expense reversal');
  select id into strict v_expense_reverse from public.expenses
  where reversal_of_id=v_expense and status='POSTED';
  if v_expense_reverse is distinct from (v_reversed->>'reversal_expense_id')::bigint then
    raise exception 'Expense reversal ID differs from the RPC response';
  end if;
  perform pg_temp.fx_assert_reversed_journal('EXPENSE',v_expense,(v_reversed->>'reversal_journal_id')::bigint);
  if v_invoice_28 is distinct from (select to_jsonb(p) from public.purchase_invoices p where id=28) then
    raise exception 'Fixture changed purchase invoice 28';
  end if;
end
$test$;

rollback;
