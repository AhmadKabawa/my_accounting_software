-- Run after staging 57 and 58 in a disposable database. Use psql -v ON_ERROR_STOP=1.
-- Supply fixture IDs in the same connection (see 59_sales_history_returns.md).
begin;
do $$
declare name text;
begin
  foreach name in array array['get_sales_history(jsonb)','get_sale_return_context(bigint)',
      'create_and_post_sales_return(jsonb)','get_sales_history_document(bigint,boolean)']
  loop
    if has_function_privilege('anon','public.'||name,'execute')
      or not has_function_privilege('authenticated','public.'||name,'execute') then
      raise exception 'Unexpected RPC grants: %',name;
    end if;
  end loop;
  if has_table_privilege('authenticated','erp.sales_return_requests','select') then
    raise exception 'Return replay records exposed';
  end if;
end $$;

create function pg_temp.return_request(p_sale bigint,p_warehouse bigint,p_method text,p_session bigint,
  p_line bigint,p_qty numeric,p_condition text default 'SELLABLE')
returns jsonb language sql as $$
  select jsonb_strip_nulls(jsonb_build_object('request_id',gen_random_uuid(),'sale_id',p_sale,
    'warehouse_id',p_warehouse,'refund_method',p_method,'session_id',p_session,
    'items',jsonb_build_array(jsonb_build_object('sale_item_id',p_line,'quantity',p_qty::text,
      'condition',p_condition,'reason','POS-06 rollback fixture','restock',true))))
$$;

create function pg_temp.expect_return_error(p_request jsonb,p_state text)
returns void language plpgsql as $$
begin
  begin
    perform public.create_and_post_sales_return(p_request);
  exception when others then
    if sqlstate<>p_state then raise; end if;
    return;
  end;
  raise exception 'Request should have failed with %',p_state;
end $$;

create function pg_temp.reject_refund_post() returns trigger language plpgsql as $$
begin
  if new.payment_type='REFUND' and new.status='POSTED'
      and current_setting('sales.test.block_payment',true)='yes' then
    raise exception using message='Injected payment failure',errcode='ERP22';
  end if;
  return new;
end $$;
create trigger test_reject_refund_post before update of status on public.payments
  for each row execute function pg_temp.reject_refund_post();

do $$
declare
  u uuid:=nullif(current_setting('sales.test.actor',true),'')::uuid;
  no_shift uuid:=nullif(current_setting('sales.test.no_shift_actor',true),'')::uuid;
  forbidden uuid:=nullif(current_setting('sales.test.forbidden_actor',true),'')::uuid;
  v_cash_sale bigint:=nullif(current_setting('sales.test.cash_sale',true),'')::bigint;
  v_credit_sale bigint:=nullif(current_setting('sales.test.credit_sale',true),'')::bigint;
  v_anonymous_sale bigint:=nullif(current_setting('sales.test.anonymous_sale',true),'')::bigint;
  v_no_damage_sale bigint:=nullif(current_setting('sales.test.no_damage_sale',true),'')::bigint;
  v_session bigint:=nullif(current_setting('sales.test.session',true),'')::bigint;
  a record; b record; c record; d record; h jsonb; req jsonb; posted jsonb; credit jsonb;
  sellable_stock numeric; damaged_stock numeric; damaged_wh bigint; account bigint;
  expected_before numeric; expected_after numeric; count_before bigint;
  cash_before numeric; credit_due numeric; credit_paid numeric; paid_after numeric;
  p_id bigint; p_amount numeric; remaining numeric; v_second jsonb; v_last jsonb;
  v_counts jsonb; v_close jsonb; v_attempt uuid:=gen_random_uuid();
begin
  if u is null or no_shift is null or forbidden is null or v_cash_sale is null or v_credit_sale is null
    or v_anonymous_sale is null or v_no_damage_sale is null or v_session is null then
    raise exception 'Provide all disposable sales fixtures; no records are auto-selected';
  end if;
  if to_regprocedure('erp.pos_expected_for_account(bigint,bigint,bigint)') is null then
    raise exception 'Install v57 first to exercise actual expected cash';
  end if;
  select s.branch_id,s.invoice_number,s.currency_id,i.* into strict a from public.sales s
    join public.sale_items i on i.sale_id=s.id where s.id=v_cash_sale and s.doc_status='POSTED';
  select i.* into strict b from public.sale_items i where i.sale_id=v_credit_sale;
  select i.* into strict c from public.sale_items i where i.sale_id=v_anonymous_sale;
  select i.* into strict d from public.sale_items i where i.sale_id=v_no_damage_sale;
  select id into strict damaged_wh from public.warehouses
    where branch_id=a.branch_id and warehouse_type='DAMAGED' and is_active;

  perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);
  perform set_config('request.jwt.claim.sub',u::text,true);
  if erp.has_permission('finance.payments') then
    raise exception 'Fixture must demonstrate the cashier has no finance.payments';
  end if;

  -- S80-AC1: search number and paginate under the cashier's scope.
  h:=public.get_sales_history(jsonb_build_object('search',a.invoice_number,'limit',1));
  if (h->'rows'->0->>'id')::bigint is distinct from v_cash_sale then
    raise exception 'Invoice not found by number';
  end if;

  h:=public.get_sale_return_context(v_cash_sale);
  cash_before:=(h->>'cash_limit')::numeric;
  if (h->>'refund_session_id')::bigint is distinct from v_session
    or cash_before<=0 or a.quantity<2 then
    raise exception 'Cash sale fixture must be paid and belong to the cashier test branch';
  end if;
  select fa.id into strict account from public.pos_sessions ps
    join public.pos_terminals t on t.id=ps.pos_terminal_id
    join public.cashbox_accounts ca on ca.cashbox_id=t.cashbox_id and ca.is_active
    join public.financial_accounts fa on fa.cashbox_account_id=ca.id
    where ps.id=v_session and fa.currency_id=a.currency_id and fa.is_active and fa.type='CASH';
  expected_before:=erp.pos_expected_for_account(v_session,account);
  select coalesce((select quantity_on_hand from public.inventory_balances
    where warehouse_id=a.warehouse_id and variant_id=a.variant_id),0) into sellable_stock;
  select count(*) into count_before from public.sales_returns where sale_id=v_cash_sale;

  req:=pg_temp.return_request(v_cash_sale,a.warehouse_id,'CASH_REFUND',v_session,a.id,1);
  perform pg_temp.expect_return_error(pg_temp.return_request(
    v_cash_sale,a.warehouse_id,'CASH_REFUND',v_session,a.id,a.quantity+1),'ERP22');
  perform pg_temp.expect_return_error(req||'{"unit_refund_price":"99999"}','ERP22');
  perform pg_temp.expect_return_error(pg_temp.return_request(
    v_anonymous_sale,c.warehouse_id,'CUSTOMER_CREDIT',null,c.id,1),'ERP22');
  if current_setting('sales.test.synthetic',true)='on' then
    -- Simulate a branch without a damaged destination, then restore the
    -- test terminal's existing configuration within the rollback transaction.
    update public.warehouses set is_active=false where id=damaged_wh;
  end if;
  perform pg_temp.expect_return_error(pg_temp.return_request(
    v_no_damage_sale,d.warehouse_id,'CUSTOMER_CREDIT',null,d.id,1,'DAMAGED'),'ERP22');
  if current_setting('sales.test.synthetic',true)='on' then
    update public.warehouses set is_active=true where id=damaged_wh;
  end if;

  -- S19-AC2: inject failure into the payment post and verify atomic rollback.
  perform set_config('sales.test.block_payment','yes',true);
  perform pg_temp.expect_return_error(req,'ERP22');
  perform set_config('sales.test.block_payment','no',true);
  if (select count(*) from public.sales_returns where sale_id=v_cash_sale)<>count_before
    or erp.pos_expected_for_account(v_session,account) is distinct from expected_before then
    raise exception 'Failed payment left a return or cash movement';
  end if;

  perform set_config('request.jwt.claim.sub',no_shift::text,true);
  perform pg_temp.expect_return_error(req,'ERP22');
  perform set_config('request.jwt.claim.sub',forbidden::text,true);
  perform pg_temp.expect_return_error(req,'ERP16');
  perform set_config('request.jwt.claim.sub',u::text,true);

  posted:=public.create_and_post_sales_return(req);
  if public.create_and_post_sales_return(req) is distinct from posted then
    raise exception 'Retry did not return the same result';
  end if;
  perform pg_temp.expect_return_error(req||'{"warehouse_id":0}','ERP22');
  p_id:=(posted->>'payment_id')::bigint;
  p_amount:=(posted->>'total_refund')::numeric;
  if not exists(select 1 from public.payments p join public.payment_allocations al on al.payment_id=p.id
      where p.id=p_id and p.pos_session_id=v_session and p.status='POSTED' and p.payment_type='REFUND'
      and al.sales_return_id=(posted->>'return_id')::bigint and al.settled_amount=p_amount) then
    raise exception 'Return did not have a posted shift-specific cash refund';
  end if;
  h:=public.get_sales_history_document((posted->>'return_id')::bigint,true);
  if (h->>'payments_hidden')::boolean is distinct from true or h->'payments'<>'[]'::jsonb then
    raise exception 'Uncounted shift payment was exposed by the history endpoint';
  end if;
  expected_after:=erp.pos_expected_for_account(v_session,account);
  if expected_after is distinct from expected_before-p_amount then
    raise exception 'Shift expected cash did not subtract CUSTOMER_REFUND';
  end if;
  if (public.get_sale_return_context(v_cash_sale)->>'cash_limit')::numeric
    is distinct from cash_before-p_amount then raise exception 'Cash refund ceiling did not decrease'; end if;

  -- S19-AC1: sellable inventory increases; S19-AC3: damaged inventory is separate.
  if (select quantity_on_hand from public.inventory_balances where warehouse_id=a.warehouse_id
       and variant_id=a.variant_id) is distinct from sellable_stock+1 then
    raise exception 'Sellable inventory was not restored';
  end if;
  select coalesce((select quantity_on_hand from public.inventory_balances
    where warehouse_id=damaged_wh and variant_id=a.variant_id),0) into damaged_stock;
  remaining:=a.quantity-1;
  if current_setting('sales.test.synthetic',true)='on' then
    v_second:=public.create_and_post_sales_return(pg_temp.return_request(
      v_cash_sale,a.warehouse_id,'CASH_REFUND',v_session,a.id,1,'DAMAGED'));
    v_last:=public.create_and_post_sales_return(pg_temp.return_request(
      v_cash_sale,a.warehouse_id,'CASH_REFUND',v_session,a.id,remaining-1,'DAMAGED'));
    if p_amount<>3.34 or (v_second->>'total_refund')::numeric<>3.33
      or (v_last->>'total_refund')::numeric<>3.34 then
      raise exception 'Cumulative split was not 3.34 + 3.33 + 3.34';
    end if;
    if (select count(*)=3 and bool_and(x.refund_tax_amount=0.40)
        from public.sales_return_items x join public.sales_returns sr on sr.id=x.sales_return_id
        where sr.sale_id=v_cash_sale and sr.status='POSTED') is distinct from true then
      raise exception 'Original tax was not reversed in proportion to returned quantity';
    end if;
    if (select sum(sr.subtotal) from public.sales_returns sr
        where sr.sale_id=v_cash_sale and sr.status='POSTED')
      is distinct from (select total_amount from public.sales where id=v_cash_sale) then
      raise exception 'Full return does not match the saved invoice total';
    end if;
  else
    perform public.create_and_post_sales_return(pg_temp.return_request(
      v_cash_sale,a.warehouse_id,'CASH_REFUND',v_session,a.id,remaining,'DAMAGED'));
  end if;
  if (select quantity_on_hand from public.inventory_balances where warehouse_id=damaged_wh
       and variant_id=a.variant_id) is distinct from damaged_stock+remaining
    or (select quantity_on_hand from public.inventory_balances where warehouse_id=a.warehouse_id
       and variant_id=a.variant_id) is distinct from sellable_stock+1 then
    raise exception 'Damaged return entered sellable stock or was not restored to damaged stock';
  end if;
  perform pg_temp.expect_return_error(pg_temp.return_request(
    v_cash_sale,a.warehouse_id,'CASH_REFUND',v_session,a.id,1),'ERP22');

  select o_due,o_paid into credit_due,credit_paid from erp.doc_due_paid('SALE',v_credit_sale);
  if credit_paid>=credit_due then raise exception 'Credit fixture must be unpaid or partially paid'; end if;
  perform pg_temp.expect_return_error(pg_temp.return_request(
    v_credit_sale,b.warehouse_id,'CASH_REFUND',v_session,b.id,b.quantity),'ERP22');
  credit:=public.create_and_post_sales_return(pg_temp.return_request(
    v_credit_sale,b.warehouse_id,'CUSTOMER_CREDIT',null,b.id,b.quantity));
  select o_paid into paid_after from erp.doc_due_paid('SALE',v_credit_sale);
  if paid_after is distinct from credit_paid
    or (select o_due from erp.doc_due_paid('SALE',v_credit_sale))
       is distinct from credit_due-(credit->>'total_refund')::numeric
    or credit->>'payment_id' is not null then
    raise exception 'Credit changed received payments or reduced the net debt twice';
  end if;

  if current_setting('sales.test.synthetic',true)='on' then
    -- Actual 57 count and close RPCs, using the expected amounts including
    -- the posted outbound CUSTOMER_REFUND. No physical counts are fabricated
    -- for a real drawer: this is a fresh fixture shift.
    select jsonb_agg(jsonb_build_object('currency_id',currency_id,'counted_amount',
      erp.pos_expected_for_account(v_session,account_id)::text))
      into v_counts from erp.pos_cash_accounts_to_count(v_session,
        (select pos_terminal_id from public.pos_sessions where id=v_session));
    h:=public.pos_expected_cash(v_session,v_counts,v_attempt);
    select jsonb_agg(jsonb_build_object('currency_id',x->'currency_id',
      'counted_amount',x->>'counted_amount','expected_amount',x->>'expected_amount'))
      into v_counts from jsonb_array_elements(h) x;
    v_close:=public.pos_close_shift(v_session,v_counts,v_attempt);
    if not exists(select 1 from public.pos_sessions where id=v_session and status='CLOSED') then
      raise exception 'Fixture shift did not close: %',v_close;
    end if;
  end if;
end $$;
rollback;
