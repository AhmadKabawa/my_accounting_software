-- B-71: SQL simulation, not an HTTP/PostgREST/JWT signature verification.
-- Run as migration owner on TEST project only, in one connection.
-- Every fixture, DML, RPC side effect and test helper is rolled back.
-- Identity sequence increments are not transactional (gaps can remain).
BEGIN;
SET LOCAL statement_timeout = '90s';
SET LOCAL lock_timeout = '8s';
CREATE TEMP TABLE b71_results (
  seq integer GENERATED ALWAYS AS IDENTITY,
  test text NOT NULL, expected text NOT NULL, actual text NOT NULL,
  ok boolean NOT NULL, error_message text
) ON COMMIT DROP;
CREATE TEMP TABLE b71_context (
  branch_id bigint, source_wh bigint, dest_wh bigint, currency_id bigint,
  variant_id bigint, supplier_id bigint, supplier_party bigint, account_id bigint
) ON COMMIT DROP;
GRANT SELECT ON b71_context TO authenticated;
GRANT INSERT, SELECT ON b71_results TO authenticated;
GRANT USAGE ON SEQUENCE b71_results_seq_seq TO authenticated;

-- Each case is a subtransaction. Unexpected successes of rejected DML
-- are rolled back immediately, so later cases cannot mask a failure.
CREATE FUNCTION pg_temp.b71_case(p_test text, p_sql text, p_expected text,
  p_assert text DEFAULT NULL, p_reset boolean DEFAULT true)
RETURNS void LANGUAGE plpgsql SECURITY INVOKER SET search_path TO '' AS $$
DECLARE v_actual text := '00000'; v_msg text; v_n bigint; v_ok boolean;
BEGIN
  IF p_reset THEN PERFORM set_config('erp.system_post','off',true); END IF;
  BEGIN
    EXECUTE p_sql;
    GET DIAGNOSTICS v_n = ROW_COUNT;
    IF p_expected <> '00000' THEN
      RAISE EXCEPTION USING ERRCODE='B7101', MESSAGE='unexpected success';
    END IF;
    IF v_n = 0 THEN RAISE EXCEPTION 'statement affected 0 rows'; END IF;
    IF p_assert IS NOT NULL THEN
      EXECUTE p_assert INTO v_ok;
      IF v_ok IS DISTINCT FROM true THEN RAISE EXCEPTION 'postcondition false'; END IF;
    END IF;
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_actual = RETURNED_SQLSTATE, v_msg = MESSAGE_TEXT;
    IF v_actual = 'B7101' THEN v_actual := '00000'; END IF;
  END;
  INSERT INTO pg_temp.b71_results(test,expected,actual,ok,error_message)
    VALUES(p_test,p_expected,v_actual,v_actual=p_expected,v_msg);
END $$;
CREATE FUNCTION pg_temp.b71_login(p_role text) RETURNS void
LANGUAGE plpgsql SECURITY INVOKER SET search_path TO '' AS $$
DECLARE v_uid uuid;
BEGIN
  v_uid := ('b7100000-0000-4000-8000-' || case p_role
    when 'SUPER_ADMIN' then '000000000001' when 'MANAGER' then '000000000002'
    when 'ACCOUNTANT' then '000000000003' when 'PURCHASER' then '000000000004'
    when 'AUDITOR' then '000000000005' end)::uuid;
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub',v_uid,'role','authenticated','aud','authenticated')::text,true);
  PERFORM set_config('erp.system_post','off',true);
  IF auth.uid() IS DISTINCT FROM v_uid OR current_user <> 'authenticated' THEN
    RAISE EXCEPTION 'invalid simulated session';
  END IF;
END $$;

GRANT EXECUTE ON FUNCTION pg_temp.b71_case(text,text,text,text,boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION pg_temp.b71_login(text) TO authenticated;

DO $fixtures$
DECLARE r text; i integer := 0; u uuid; party bigint; emp bigint; sup bigint; sp bigint;
        b bigint; w1 bigint; w2 bigint; cur bigint; var bigint; acct bigint;
BEGIN
  -- Reuse only active test master data; never disable document triggers.
  SELECT f.branch_id,f.currency_id,f.id INTO b,cur,acct
  FROM public.financial_accounts f JOIN public.currencies c ON c.id=f.currency_id
  WHERE f.is_active AND c.is_active AND c.is_base AND f.gl_account_id IS NOT NULL
    AND f.branch_id IS NOT NULL ORDER BY f.id LIMIT 1;
  SELECT id INTO w1 FROM public.warehouses WHERE branch_id=b AND is_active AND warehouse_type='GENERAL' ORDER BY id LIMIT 1;
  SELECT id INTO w2 FROM public.warehouses WHERE branch_id=b AND is_active AND id<>w1 AND warehouse_type IN ('GENERAL','SHOP_FLOOR') ORDER BY id LIMIT 1;
  SELECT pv.id INTO var FROM public.product_variants pv WHERE pv.is_active ORDER BY pv.id LIMIT 1;
  IF b IS NULL OR w1 IS NULL OR w2 IS NULL OR cur IS NULL OR var IS NULL OR acct IS NULL THEN
    RAISE EXCEPTION 'B71 fixture precondition: active base cash account, two warehouses, variant required';
  END IF;
  -- Abort instead of touching an existing fixture.
  IF EXISTS (SELECT 1 FROM auth.users WHERE id::text LIKE 'b7100000-0000-4000-8000-%')
    OR EXISTS (SELECT 1 FROM public.parties WHERE code LIKE 'B71-TEST-%')
    OR EXISTS (SELECT 1 FROM public.payments WHERE id BETWEEN 710000000100 AND 710000000999)
    OR EXISTS (SELECT 1 FROM public.purchase_invoices WHERE id BETWEEN 710000000100 AND 710000000999)
    OR EXISTS (SELECT 1 FROM public.purchase_returns WHERE id BETWEEN 710000000100 AND 710000000999)
    OR EXISTS (SELECT 1 FROM public.stock_transfers WHERE id BETWEEN 710000000100 AND 710000000999)
    OR EXISTS (SELECT 1 FROM public.stock_adjustments WHERE id BETWEEN 710000000100 AND 710000000999)
  THEN RAISE EXCEPTION 'B71 fixture identifiers already in use'; END IF;

  ALTER TABLE public.parties DISABLE TRIGGER USER;
  ALTER TABLE public.employees DISABLE TRIGGER USER;
  -- auth.users is owned by supabase_auth_admin. Live catalog has no USER triggers.
  -- Abort if this ever changes; postgres must not try to impersonate its owner.
  IF EXISTS (SELECT 1 FROM pg_trigger WHERE tgrelid='auth.users'::regclass AND NOT tgisinternal) THEN
    RAISE EXCEPTION 'B71 fixture requires owner-assisted disabling of auth.users USER triggers';
  END IF;
  ALTER TABLE public.users DISABLE TRIGGER USER;
  ALTER TABLE public.user_roles DISABLE TRIGGER USER;
  ALTER TABLE public.user_branch_access DISABLE TRIGGER USER;
  FOREACH r IN ARRAY ARRAY['SUPER_ADMIN','MANAGER','ACCOUNTANT','PURCHASER','AUDITOR'] LOOP
    i := i + 1;
    u := ('b7100000-0000-4000-8000-' || lpad(i::text,12,'0'))::uuid;
    INSERT INTO public.parties(party_type,code,name) VALUES('PERSON','B71-TEST-'||r,'B71 test '||r) RETURNING id INTO party;
    INSERT INTO public.employees(party_id,employee_code,branch_id) VALUES(party,'B71-TEST-'||r,b) RETURNING id INTO emp;
    INSERT INTO auth.users(id,aud,role,email,created_at,updated_at)
      VALUES(u,'authenticated','authenticated','b71-'||lower(r)||'@example.invalid',now(),now());
    INSERT INTO public.users(id,employee_id,username,email) VALUES(u,emp,'b71-test-'||lower(r),'b71-'||lower(r)||'@example.invalid');
    INSERT INTO public.user_roles(user_id,role_id) SELECT u,id FROM public.roles WHERE code=r;
    IF NOT FOUND THEN RAISE EXCEPTION 'missing role %',r; END IF;
    INSERT INTO public.user_branch_access(user_id,branch_id,can_view,can_operate) VALUES(u,b,true,true);
  END LOOP;
  INSERT INTO public.parties(party_type,code,name) VALUES('COMPANY','B71-TEST-SUPPLIER','B71 test supplier') RETURNING id INTO sp;
  ALTER TABLE public.parties ENABLE TRIGGER USER;
  ALTER TABLE public.employees ENABLE TRIGGER USER;
  -- auth.users had no USER triggers; none were disabled.
  ALTER TABLE public.users ENABLE TRIGGER USER;
  ALTER TABLE public.user_roles ENABLE TRIGGER USER;
  ALTER TABLE public.user_branch_access ENABLE TRIGGER USER;
  INSERT INTO public.suppliers(party_id,supplier_code,default_currency_id)
    VALUES(sp,'B71-TEST-SUPPLIER',cur) RETURNING id INTO sup;
  INSERT INTO pg_temp.b71_context VALUES(b,w1,w2,cur,var,sup,sp,acct);
END $fixtures$;

SET LOCAL ROLE authenticated;
DO $tests$
DECLARE c record; s text; r text; cmd text; check_sql text; t text; col text; docid bigint;
BEGIN
  SELECT * INTO c FROM pg_temp.b71_context;
  PERFORM pg_temp.b71_login('SUPER_ADMIN');
  PERFORM pg_temp.b71_case('sys_begin denied authenticated','SELECT erp.sys_begin()','42501');
  PERFORM pg_temp.b71_case('sys_begin denied anon ACL',
    'SELECT 1','00000','SELECT NOT has_function_privilege(''anon'',''erp.sys_begin()'',''EXECUTE'')');

  -- The authorized roles create real DRAFT headers; all checks run under RLS.
  PERFORM pg_temp.b71_login('ACCOUNTANT');
  PERFORM pg_temp.b71_case('payments default DRAFT',format(
    'INSERT INTO public.payments(id,party_id,branch_id,payment_type,payment_date,notes) OVERRIDING SYSTEM VALUE VALUES(710000000101,%s,%s,''SUPPLIER_PAYMENT'',now(),''B71-TEST'')',c.supplier_party,c.branch_id),
    '00000','SELECT status=''DRAFT'' FROM public.payments WHERE id=710000000101');
  PERFORM pg_temp.b71_case('payments explicit DRAFT',format(
    'INSERT INTO public.payments(id,party_id,branch_id,payment_type,payment_date,status,notes) OVERRIDING SYSTEM VALUE VALUES(710000000102,%s,%s,''SUPPLIER_PAYMENT'',now(),''DRAFT'',''B71-TEST'')',c.supplier_party,c.branch_id),
    '00000','SELECT status=''DRAFT'' FROM public.payments WHERE id=710000000102');

  PERFORM pg_temp.b71_login('PURCHASER');
  PERFORM pg_temp.b71_case('purchase_invoices explicit DRAFT',format(
    'INSERT INTO public.purchase_invoices(id,supplier_id,branch_id,currency_id,invoice_date,subtotal,total_amount,doc_status,notes) OVERRIDING SYSTEM VALUE VALUES(710000000201,%s,%s,%s,erp.local_date(),100,100,''DRAFT'',''B71-TEST'')',c.supplier_id,c.branch_id,c.currency_id),
    '00000','SELECT doc_status=''DRAFT'' FROM public.purchase_invoices WHERE id=710000000201');
  PERFORM pg_temp.b71_case('purchase invoice item',format(
    'INSERT INTO public.purchase_invoice_items(id,purchase_invoice_id,variant_id,warehouse_id,quantity,unit_cost,total_cost) OVERRIDING SYSTEM VALUE VALUES(710000000601,710000000201,%s,%s,10,10,100)',c.variant_id,c.source_wh),'00000');

  PERFORM pg_temp.b71_login('MANAGER');
  PERFORM pg_temp.b71_case('stock_transfers explicit DRAFT',format(
    'INSERT INTO public.stock_transfers(id,transfer_number,from_warehouse_id,to_warehouse_id,status,notes) OVERRIDING SYSTEM VALUE VALUES(710000000401,''B71-TEST-TRANSFER'',%s,%s,''DRAFT'',''B71-TEST'')',c.source_wh,c.dest_wh),
    '00000','SELECT status=''DRAFT'' FROM public.stock_transfers WHERE id=710000000401');
  PERFORM pg_temp.b71_case('stock transfer item',format(
    'INSERT INTO public.stock_transfer_items(id,stock_transfer_id,variant_id,quantity_requested) OVERRIDING SYSTEM VALUE VALUES(710000000602,710000000401,%s,2)',c.variant_id),'00000');
  PERFORM pg_temp.b71_case('cancel draft fixture',format(
    'INSERT INTO public.stock_transfers(id,transfer_number,from_warehouse_id,to_warehouse_id,status,notes) OVERRIDING SYSTEM VALUE VALUES(710000000402,''B71-TEST-CANCEL'',%s,%s,''DRAFT'',''B71-TEST'')',c.source_wh,c.dest_wh),'00000');

  -- Existing purchase invoice must be genuinely posted before a return draft.
  -- Test invalid invoice status writes before posting it.
  FOREACH r IN ARRAY ARRAY['SUPER_ADMIN','PURCHASER'] LOOP
    PERFORM pg_temp.b71_login(r);
    FOREACH s IN ARRAY ARRAY['POSTED','REVERSED','CANCELLED'] LOOP
      PERFORM pg_temp.b71_case(r||' invoice direct INSERT '||s,format(
        'INSERT INTO public.purchase_invoices(id,supplier_id,branch_id,currency_id,invoice_date,subtotal,total_amount,doc_status) OVERRIDING SYSTEM VALUE VALUES(710000000299,%s,%s,%s,erp.local_date(),0,0,%L)',c.supplier_id,c.branch_id,c.currency_id,s),'ERP02');
      PERFORM pg_temp.b71_case(r||' invoice direct UPDATE '||s,format(
        'UPDATE public.purchase_invoices SET doc_status=%L WHERE id=710000000201',s),'ERP02');
    END LOOP;
  END LOOP;
  PERFORM pg_temp.b71_case('invoice update notes DRAFT','UPDATE public.purchase_invoices SET notes=''B71-TEST edited'' WHERE id=710000000201','00000');
  PERFORM pg_temp.b71_case('invoice same DRAFT','UPDATE public.purchase_invoices SET doc_status=doc_status WHERE id=710000000201','00000');
  PERFORM pg_temp.b71_login('AUDITOR');
  PERFORM pg_temp.b71_case('AUDITOR post_purchase_invoice','SELECT public.post_purchase_invoice(710000000201)','ERP16');
  PERFORM pg_temp.b71_login('PURCHASER');
  PERFORM pg_temp.b71_case('PURCHASER post_purchase_invoice','SELECT public.post_purchase_invoice(710000000201)','00000',
    'SELECT doc_status=''POSTED'' FROM public.purchase_invoices WHERE id=710000000201');
  PERFORM pg_temp.b71_case('invoice posted notes locked','UPDATE public.purchase_invoices SET notes=''B71-TEST forbidden'' WHERE id=710000000201','ERP01');
  PERFORM pg_temp.b71_case('invoice posted same status','UPDATE public.purchase_invoices SET doc_status=doc_status WHERE id=710000000201','00000');
  PERFORM pg_temp.b71_case('invoice child locked','UPDATE public.purchase_invoice_items SET notes=''B71-TEST forbidden'' WHERE id=710000000601','ERP03');
  PERFORM pg_temp.b71_case('purchase_returns explicit DRAFT',format(
    'INSERT INTO public.purchase_returns(id,return_number,purchase_invoice_id,supplier_id,branch_id,warehouse_id,currency_id,return_date,status,notes) OVERRIDING SYSTEM VALUE VALUES(710000000301,''B71-TEST-RETURN'',710000000201,%s,%s,%s,%s,now(),''DRAFT'',''B71-TEST'')',c.supplier_id,c.branch_id,c.source_wh,c.currency_id),
    '00000','SELECT status=''DRAFT'' FROM public.purchase_returns WHERE id=710000000301');
  PERFORM pg_temp.b71_case('purchase return item',format(
    'INSERT INTO public.purchase_return_items(id,purchase_return_id,purchase_invoice_item_id,variant_id,quantity,unit_cost,total_cost) OVERRIDING SYSTEM VALUE VALUES(710000000603,710000000301,710000000601,%s,1,10,10)',c.variant_id),'00000');

  FOREACH r IN ARRAY ARRAY['SUPER_ADMIN','ACCOUNTANT'] LOOP
    PERFORM pg_temp.b71_login(r);
    FOREACH s IN ARRAY ARRAY['POSTED','REVERSED','CANCELLED'] LOOP
      PERFORM pg_temp.b71_case(r||' payment direct INSERT '||s,format(
        'INSERT INTO public.payments(id,party_id,branch_id,payment_type,payment_date,status) OVERRIDING SYSTEM VALUE VALUES(710000000199,%s,%s,''SUPPLIER_PAYMENT'',now(),%L)',c.supplier_party,c.branch_id,s),'ERP02');
      PERFORM pg_temp.b71_case(r||' payment direct UPDATE '||s,format(
        'UPDATE public.payments SET status=%L WHERE id=710000000101',s),'ERP02');
    END LOOP;
  END LOOP;
  FOREACH r IN ARRAY ARRAY['SUPER_ADMIN','PURCHASER'] LOOP
    PERFORM pg_temp.b71_login(r);
    FOREACH s IN ARRAY ARRAY['POSTED','REVERSED','CANCELLED'] LOOP
      PERFORM pg_temp.b71_case(r||' return direct INSERT '||s,format(
        'INSERT INTO public.purchase_returns(id,return_number,purchase_invoice_id,supplier_id,branch_id,warehouse_id,currency_id,return_date,status) OVERRIDING SYSTEM VALUE VALUES(710000000399,''B71-TEST-REJECT'',710000000201,%s,%s,%s,%s,now(),%L)',c.supplier_id,c.branch_id,c.source_wh,c.currency_id,s),'ERP02');
      PERFORM pg_temp.b71_case(r||' return direct UPDATE '||s,format(
        'UPDATE public.purchase_returns SET status=%L WHERE id=710000000301',s),'ERP02');
    END LOOP;
  END LOOP;
  FOREACH r IN ARRAY ARRAY['SUPER_ADMIN','MANAGER'] LOOP
    PERFORM pg_temp.b71_login(r);
    FOREACH s IN ARRAY ARRAY['POSTED','REVERSED','CANCELLED','APPROVED','IN_TRANSIT','RECEIVED'] LOOP
      PERFORM pg_temp.b71_case(r||' transfer direct INSERT '||s,format(
        'INSERT INTO public.stock_transfers(id,transfer_number,from_warehouse_id,to_warehouse_id,status) OVERRIDING SYSTEM VALUE VALUES(710000000499,''B71-TEST-REJECT'',%s,%s,%L)',c.source_wh,c.dest_wh,s),'ERP02');
      PERFORM pg_temp.b71_case(r||' transfer direct UPDATE '||s,format(
        'UPDATE public.stock_transfers SET status=%L WHERE id=710000000401',s),'ERP02');
    END LOOP;
  END LOOP;

  -- Edge cases on remaining drafts, with actual effective role.
  FOREACH t IN ARRAY ARRAY['payments','purchase_returns','stock_transfers'] LOOP
    r := case t when 'payments' then 'ACCOUNTANT' when 'purchase_returns' then 'PURCHASER' else 'MANAGER' end;
    docid := case t when 'payments' then 710000000101 when 'purchase_returns' then 710000000301 else 710000000401 end;
    PERFORM pg_temp.b71_login(r);
    PERFORM pg_temp.b71_case(t||' DRAFT notes',format('UPDATE public.%I SET notes=''B71-TEST edited'' WHERE id=%s',t,docid),'00000');
    PERFORM pg_temp.b71_case(t||' same DRAFT',format('UPDATE public.%I SET status=status WHERE id=%s',t,docid),'00000');
  END LOOP;
  PERFORM pg_temp.b71_login('SUPER_ADMIN');
  PERFORM set_config('erp.system_post','on',true);
  PERFORM pg_temp.b71_case('forged GUC cannot post payment',
    'UPDATE public.payments SET status=''POSTED'' WHERE id=710000000101','ERP02',NULL,false);
  PERFORM pg_temp.b71_case('forged GUC cannot approve transfer',
    'UPDATE public.stock_transfers SET status=''APPROVED'' WHERE id=710000000401','ERP02',NULL,false);

  PERFORM pg_temp.b71_login('AUDITOR');
  PERFORM pg_temp.b71_case('AUDITOR post_purchase_return','SELECT public.post_purchase_return(710000000301)','ERP16');
  PERFORM pg_temp.b71_login('PURCHASER');
  PERFORM pg_temp.b71_case('PURCHASER post_purchase_return','SELECT public.post_purchase_return(710000000301)','00000',
    'SELECT status=''POSTED'' FROM public.purchase_returns WHERE id=710000000301');
  PERFORM pg_temp.b71_case('return posted notes locked','UPDATE public.purchase_returns SET notes=''B71-TEST forbidden'' WHERE id=710000000301','ERP01');
  PERFORM pg_temp.b71_case('return posted same status','UPDATE public.purchase_returns SET status=status WHERE id=710000000301','00000');
  PERFORM pg_temp.b71_case('return child locked','UPDATE public.purchase_return_items SET notes=''B71-TEST forbidden'' WHERE id=710000000603','ERP03');

  -- Payment plus counter-document. Allocate a small payment to the posted invoice.
  PERFORM pg_temp.b71_login('ACCOUNTANT');
  PERFORM pg_temp.b71_case('payment line',format(
    'INSERT INTO public.payment_lines(id,payment_id,financial_account_id,currency_id,amount,direction,line_type) OVERRIDING SYSTEM VALUE VALUES(710000000604,710000000101,%s,%s,1,''OUT'',''PAYMENT'')',c.account_id,c.currency_id),'00000');
  PERFORM pg_temp.b71_case('payment allocation',format(
    'INSERT INTO public.payment_allocations(payment_id,payment_line_id,party_id,purchase_invoice_id,debt_currency_id,source_currency_id,settled_amount,source_amount,allocation_type) VALUES(710000000101,710000000604,%s,710000000201,%s,%s,1,1,''DEBT'')',c.supplier_party,c.currency_id,c.currency_id),'00000');
  PERFORM pg_temp.b71_login('AUDITOR');
  PERFORM pg_temp.b71_case('AUDITOR post_payment','SELECT public.post_payment(710000000101)','ERP16');
  PERFORM pg_temp.b71_login('ACCOUNTANT');
  PERFORM pg_temp.b71_case('ACCOUNTANT post_payment','SELECT public.post_payment(710000000101)','00000',
    'SELECT status=''POSTED'' FROM public.payments WHERE id=710000000101');
  PERFORM pg_temp.b71_case('payment posted notes locked','UPDATE public.payments SET notes=''B71-TEST forbidden'' WHERE id=710000000101','ERP01');
  PERFORM pg_temp.b71_case('payment posted same status','UPDATE public.payments SET status=status WHERE id=710000000101','00000');
  PERFORM pg_temp.b71_case('payment line locked','UPDATE public.payment_lines SET notes=''B71-TEST forbidden'' WHERE id=710000000604','ERP03');
  PERFORM pg_temp.b71_case('payment direct reverse','UPDATE public.payments SET status=''REVERSED'' WHERE id=710000000101','ERP02');
  PERFORM pg_temp.b71_login('AUDITOR');
  PERFORM pg_temp.b71_case('AUDITOR reverse_payment','SELECT public.reverse_payment(710000000101,''B71-TEST'')','ERP16');
  PERFORM pg_temp.b71_login('ACCOUNTANT');
  PERFORM pg_temp.b71_case('ACCOUNTANT reverse_payment','SELECT public.reverse_payment(710000000101,''B71-TEST'')','00000',
    'SELECT p.status=''REVERSED'' AND EXISTS(SELECT 1 FROM public.payments x JOIN public.payment_lines l ON l.payment_id=x.id WHERE x.reversal_of_payment_id=p.id AND x.status=''POSTED'' AND l.direction=''IN'' AND l.amount=1) FROM public.payments p WHERE p.id=710000000101');

  -- Transfer transitions & preservation of existing state machine and lock.
  PERFORM pg_temp.b71_login('AUDITOR');
  PERFORM pg_temp.b71_case('AUDITOR approve_transfer','SELECT public.approve_transfer(710000000401)','ERP16');
  PERFORM pg_temp.b71_case('AUDITOR cancel_transfer','SELECT public.cancel_transfer(710000000402)','ERP16');
  PERFORM pg_temp.b71_login('MANAGER');
  PERFORM pg_temp.b71_case('MANAGER cancel DRAFT transfer','SELECT public.cancel_transfer(710000000402)','00000',
    'SELECT status=''CANCELLED'' FROM public.stock_transfers WHERE id=710000000402');
  PERFORM pg_temp.b71_case('MANAGER approve_transfer','SELECT public.approve_transfer(710000000401)','00000',
    'SELECT status=''APPROVED'' FROM public.stock_transfers WHERE id=710000000401');
  PERFORM pg_temp.b71_case('approved same state','UPDATE public.stock_transfers SET status=status WHERE id=710000000401','00000');
  PERFORM pg_temp.b71_case('approved direct shipment','UPDATE public.stock_transfers SET status=''IN_TRANSIT'' WHERE id=710000000401','ERP02');
  PERFORM pg_temp.b71_case('approved direct cancellation','UPDATE public.stock_transfers SET status=''CANCELLED'' WHERE id=710000000401','ERP02');
  PERFORM pg_temp.b71_login('AUDITOR');
  PERFORM pg_temp.b71_case('AUDITOR ship_transfer','SELECT public.ship_transfer(710000000401)','ERP16');
  PERFORM pg_temp.b71_login('MANAGER');
  PERFORM pg_temp.b71_case('MANAGER ship_transfer','SELECT public.ship_transfer(710000000401)','00000',
    'SELECT status=''IN_TRANSIT'' FROM public.stock_transfers WHERE id=710000000401');
  PERFORM pg_temp.b71_case('in transit direct receive','UPDATE public.stock_transfers SET status=''RECEIVED'' WHERE id=710000000401','ERP02');
  PERFORM pg_temp.b71_case('in transit cannot cancel RPC','SELECT public.cancel_transfer(710000000401)','ERP02');
  PERFORM pg_temp.b71_login('AUDITOR');
  PERFORM pg_temp.b71_case('AUDITOR receive_transfer','SELECT public.receive_transfer(710000000401)','ERP16');
  PERFORM pg_temp.b71_login('MANAGER');
  PERFORM pg_temp.b71_case('MANAGER receive_transfer','SELECT public.receive_transfer(710000000401)','00000',
    'SELECT status=''RECEIVED'' FROM public.stock_transfers WHERE id=710000000401');
  PERFORM pg_temp.b71_case('received transfer locked','UPDATE public.stock_transfers SET notes=''B71-TEST forbidden'' WHERE id=710000000401','ERP01');
  PERFORM pg_temp.b71_case('received same state','UPDATE public.stock_transfers SET status=status WHERE id=710000000401','00000');

  -- Existing stock-adjustment guard, unchanged by B-71.
  PERFORM pg_temp.b71_case('stock adjustment direct INSERT POSTED',format(
    'INSERT INTO public.stock_adjustments(id,adjustment_number,warehouse_id,adjustment_date,status,reason) OVERRIDING SYSTEM VALUE VALUES(710000000599,''B71-TEST-REJECT'',%s,now(),''POSTED'',''OTHER'')',c.source_wh),'ERP02');
  PERFORM pg_temp.b71_case('stock adjustment DRAFT',format(
    'INSERT INTO public.stock_adjustments(id,adjustment_number,warehouse_id,adjustment_date,status,reason) OVERRIDING SYSTEM VALUE VALUES(710000000501,''B71-TEST-ADJ'',%s,now(),''DRAFT'',''OTHER'')',c.source_wh),'00000');
  PERFORM pg_temp.b71_case('stock adjustment direct UPDATE POSTED',
    'UPDATE public.stock_adjustments SET status=''POSTED'' WHERE id=710000000501','ERP02');
END $tests$;
RESET ROLE;
-- Emit all SQLSTATEs as a compact report before forced transaction abort.
-- Even an unexpected failure is recorded and never commits.
SELECT * FROM pg_temp.b71_results ORDER BY seq;
DO $report$
DECLARE v_summary text;
BEGIN
 SELECT jsonb_build_object('total',count(*),'passed',count(*) FILTER(WHERE ok),
   'cases',jsonb_agg(jsonb_build_array(test,expected,actual,case when not ok then error_message end) ORDER BY seq))::text
 INTO v_summary FROM pg_temp.b71_results;
 RAISE EXCEPTION 'B71_TEST_ROLLBACK %',v_summary;
END $report$;
ROLLBACK;
