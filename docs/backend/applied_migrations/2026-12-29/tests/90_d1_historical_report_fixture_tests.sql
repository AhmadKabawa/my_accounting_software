-- Test-only synthetic historical report fixtures. Not a test of sales posting RPCs.
-- Everything including temporary trigger changes is enclosed by the single ROLLBACK.
BEGIN;
SET LOCAL lock_timeout='4s';
SET LOCAL statement_timeout='60s';
DO $seed$
DECLARE
 tag text := 'T90_'||left(replace(gen_random_uuid()::text,'-',''),10);
 b bigint; outside_b bigint; w bigint; outside_w bigint; central_w bigint;
 read_uid uuid; cost_uid uuid; denied_uid uuid; cashier_uid uuid;
 role_key bigint; actor_uid uuid; party_key bigint; employee_key bigint; idx int;
 c_a bigint; c_b bigint; code_a text; code_b text; t bigint; prod bigint;
 v1 bigint; v2 bigint; v3 bigint; terminal bigint; outside_terminal bigint;
 sess bigint; outside_sess bigint; sa bigint; sb bigint; outside_sale bigint; line_a bigint;
 ret bigint; day date := date '2026-12-15'; ts timestamptz;
 relation_name text;
BEGIN
 -- Setup only: historical row images intentionally include mismatched currency
 -- and negative/missing cost. Do not bypass posting in product operations.
 -- Constraints/FKs remain active; transaction-level locks prevent concurrent changes.
 FOREACH relation_name IN ARRAY ARRAY['roles','role_permissions','users','user_roles','user_branch_access','products','product_variants','pos_terminals','pos_sessions','sales','sale_items','sales_returns','sales_return_items'] LOOP
  EXECUTE format('alter table public.%I disable trigger user',relation_name);
 END LOOP;
 PERFORM set_config('request.jwt.claims','{"sub":"e509914b-a309-4da1-8dab-210860c32e35","role":"authenticated"}',true);
 ts := (day::timestamp + interval '12 hours') at time zone coalesce(erp.get_setting('TIMEZONE'),'Asia/Damascus');
 SELECT id,code INTO c_a,code_a FROM public.currencies WHERE is_active ORDER BY id LIMIT 1;
 SELECT id,code INTO c_b,code_b FROM public.currencies WHERE is_active AND id<>c_a ORDER BY id LIMIT 1;
 ASSERT c_a IS NOT NULL AND c_b IS NOT NULL;
 INSERT INTO public.branches(code,name) VALUES(tag||'A',tag||'A') RETURNING id INTO b;
 INSERT INTO public.branches(code,name) VALUES(tag||'B',tag||'B') RETURNING id INTO outside_b;
 INSERT INTO public.warehouses(branch_id,code,name) VALUES(b,tag||'W',tag||'W') RETURNING id INTO w;
 INSERT INTO public.warehouses(branch_id,code,name) VALUES(outside_b,tag||'X',tag||'X') RETURNING id INTO outside_w;
 INSERT INTO public.warehouses(branch_id,code,name) VALUES(NULL,tag||'C',tag||'C') RETURNING id INTO central_w;
 FOR idx IN 1..4 LOOP
  actor_uid := gen_random_uuid();
  INSERT INTO public.roles(code,name) VALUES(tag||idx,tag||idx) RETURNING id INTO role_key;
  INSERT INTO public.role_permissions(role_id,permission_id)
   SELECT role_key,id FROM public.permissions WHERE (idx IN (1,2) AND code='reports.view') OR (idx IN (2,3) AND code='costs.view');
  INSERT INTO auth.users(id,email,aud,role) VALUES(actor_uid,lower(tag)||idx||'@example.invalid','authenticated','authenticated');
  INSERT INTO public.parties(party_type,name) VALUES('PERSON',tag||idx) RETURNING id INTO party_key;
  INSERT INTO public.employees(party_id,branch_id,employee_code) VALUES(party_key,b,tag||idx) RETURNING id INTO employee_key;
  INSERT INTO public.users(id,employee_id,username,email) VALUES(actor_uid,employee_key,lower(tag)||idx,lower(tag)||idx||'@example.invalid');
  INSERT INTO public.user_roles(user_id,role_id) VALUES(actor_uid,role_key);
  INSERT INTO public.user_branch_access(user_id,branch_id,can_view,can_operate) VALUES(actor_uid,b,true,false);
  CASE idx WHEN 1 THEN read_uid:=actor_uid; WHEN 2 THEN cost_uid:=actor_uid; WHEN 3 THEN denied_uid:=actor_uid; ELSE cashier_uid:=actor_uid; END CASE;
 END LOOP;
 SELECT id INTO t FROM public.product_types ORDER BY id LIMIT 1;
 INSERT INTO public.products(name,slug,product_type_id,status) VALUES(tag,lower(tag),t,'published') RETURNING id INTO prod;
 INSERT INTO public.product_variants(product_id,sku,variant_key,variant_name) VALUES(prod,tag||'1','t90-1',tag||'1') RETURNING id INTO v1;
 INSERT INTO public.product_variants(product_id,sku,variant_key,variant_name) VALUES(prod,tag||'2','t90-2',tag||'2') RETURNING id INTO v2;
 INSERT INTO public.product_variants(product_id,sku,variant_key,variant_name) VALUES(prod,tag||'3','t90-3',tag||'3') RETURNING id INTO v3;
 INSERT INTO public.variant_costs(variant_id,currency_id,average_cost) VALUES(v1,c_a,10),(v2,c_a,5);
 INSERT INTO public.inventory_balances(warehouse_id,variant_id,quantity_on_hand) VALUES(w,v1,5),(w,v2,-2),(w,v3,1);
 INSERT INTO public.pos_terminals(branch_id,name,code,default_warehouse_id) VALUES(b,tag||'P',tag||'P',w) RETURNING id INTO terminal;
 INSERT INTO public.pos_terminals(branch_id,name,code,default_warehouse_id) VALUES(outside_b,tag||'Q',tag||'Q',outside_w) RETURNING id INTO outside_terminal;
 INSERT INTO public.pos_sessions(pos_terminal_id,cashier_user_id,opened_at,closed_at,status) VALUES(terminal,cashier_uid,ts-interval '1 hour',ts+interval '1 hour','CLOSED') RETURNING id INTO sess;
 INSERT INTO public.pos_sessions(pos_terminal_id,cashier_user_id,opened_at,closed_at,status) VALUES(outside_terminal,cashier_uid,ts-interval '1 hour',ts+interval '1 hour','CLOSED') RETURNING id INTO outside_sess;
 INSERT INTO public.sales(branch_id,pos_terminal_id,pos_session_id,invoice_number,sale_date,currency_id,exchange_rate,subtotal,total_amount,total_base,doc_status,posted_at) VALUES(b,terminal,sess,tag||'A',ts,c_a,1,100,100,100,'POSTED',ts) RETURNING id INTO sa;
 INSERT INTO public.sales(branch_id,pos_terminal_id,pos_session_id,invoice_number,sale_date,currency_id,exchange_rate,subtotal,total_amount,total_base,doc_status,posted_at) VALUES(b,terminal,sess,tag||'B',ts,c_b,1,20,20,20,'POSTED',ts) RETURNING id INTO sb;
 INSERT INTO public.sales(branch_id,pos_terminal_id,pos_session_id,invoice_number,sale_date,currency_id,exchange_rate,subtotal,total_amount,total_base,doc_status,posted_at) VALUES(outside_b,outside_terminal,outside_sess,tag||'O',ts,c_a,1,999,999,999,'POSTED',ts) RETURNING id INTO outside_sale;
 INSERT INTO public.sales(branch_id,pos_terminal_id,pos_session_id,invoice_number,sale_date,currency_id,exchange_rate,subtotal,total_amount,total_base,doc_status) VALUES(b,terminal,sess,tag||'D',ts,c_a,1,999,999,999,'DRAFT'),(b,terminal,sess,tag||'Z',ts-interval '1 day',c_a,1,999,999,999,'POSTED');
 INSERT INTO public.sale_items(sale_id,variant_id,warehouse_id,quantity,list_price,list_price_currency_id,unit_price,unit_cost,unit_cost_currency_id,total_price) VALUES(sa,v1,w,3,100.0/3,c_a,100.0/3,10,c_a,100) RETURNING id INTO line_a;
 INSERT INTO public.sale_items(sale_id,variant_id,warehouse_id,quantity,list_price,list_price_currency_id,unit_price,unit_cost,unit_cost_currency_id,total_price) VALUES(sb,v1,w,1,20,c_b,20,10,c_a,20);
 INSERT INTO public.sales_returns(return_number,sale_id,branch_id,warehouse_id,currency_id,return_date,status,subtotal,total_base,posted_at) VALUES(tag||'R',sa,b,w,c_a,ts,'POSTED',30,30,ts) RETURNING id INTO ret;
 INSERT INTO public.sales_return_items(sales_return_id,sale_item_id,variant_id,quantity,unit_refund_price,total_refund,refund_tax_amount,restock) VALUES(ret,line_a,v1,1,20,20,0,true),(ret,line_a,v1,1,10,10,0,false);
 PERFORM set_config('d1.test.read_user',read_uid::text,true);
 PERFORM set_config('d1.test.cost_user',cost_uid::text,true);
 PERFORM set_config('d1.test.denied_user',denied_uid::text,true);
 PERFORM set_config('d1.test.branch',b::text,true);
 PERFORM set_config('d1.test.outside_branch',outside_b::text,true);
 PERFORM set_config('d1.test.warehouse',w::text,true);
 PERFORM set_config('d1.test.central_warehouse',central_w::text,true);
 PERFORM set_config('d1.test.sale',sa::text,true);
 PERFORM set_config('d1.test.outside_sale',outside_sale::text,true);
 PERFORM set_config('d1.test.cashier',cashier_uid::text,true);
 PERFORM set_config('d1.test.day',day::text,true);
 PERFORM set_config('d1.test.currency_a',code_a,true);
 PERFORM set_config('d1.test.currency_b',code_b,true);
 -- Re-enable before executing authenticated read assertions. Entire setup rolls back.
 FOREACH relation_name IN ARRAY ARRAY['roles','role_permissions','users','user_roles','user_branch_access','products','product_variants','pos_terminals','pos_sessions','sales','sale_items','sales_returns','sales_return_items'] LOOP
  EXECUTE format('alter table public.%I enable trigger user',relation_name);
 END LOOP;
END $seed$;
DO $test$
DECLARE
  sig text := 'public.get_d1_report(text,date,date,bigint,bigint,text,text,integer,integer,text,boolean)';
  helper text := 'erp.d1_cashier_for_sale(bigint)';
  read_user uuid := current_setting('d1.test.read_user')::uuid;
  cost_user uuid := current_setting('d1.test.cost_user')::uuid;
  denied_user uuid := current_setting('d1.test.denied_user')::uuid;
  branch bigint := current_setting('d1.test.branch')::bigint;
  outside_branch bigint := current_setting('d1.test.outside_branch')::bigint;
  warehouse bigint := current_setting('d1.test.warehouse')::bigint;
  central_warehouse bigint := current_setting('d1.test.central_warehouse')::bigint;
  sale bigint := current_setting('d1.test.sale')::bigint;
  outside_sale bigint := current_setting('d1.test.outside_sale')::bigint;
  cashier uuid := current_setting('d1.test.cashier')::uuid;
  day date := current_setting('d1.test.day')::date;
  result jsonb;
  page_one jsonb;
  page_two jsonb;
  actor uuid;
BEGIN
  IF has_function_privilege('anon',sig,'EXECUTE') OR has_function_privilege('anon',helper,'EXECUTE')
    OR has_function_privilege('service_role',sig,'EXECUTE') OR has_function_privilege('service_role',helper,'EXECUTE')
    OR NOT has_function_privilege('authenticated',sig,'EXECUTE')
    OR NOT has_function_privilege('authenticated',helper,'EXECUTE') THEN
    RAISE EXCEPTION 'D1 function ACL incorrect';
  END IF;
  FOREACH actor IN ARRAY ARRAY[read_user,cost_user,denied_user] LOOP
    PERFORM set_config('request.jwt.claim.sub',actor::text,true);
    PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
    SET LOCAL ROLE authenticated;
    IF actor = denied_user THEN
      BEGIN
        PERFORM public.get_d1_report('sales',day,day,branch,NULL,'','',1,25,'dimension',true);
        RAISE EXCEPTION 'Non-report actor admitted';
      EXCEPTION WHEN insufficient_privilege THEN NULL;
      END;
      IF EXISTS(SELECT 1 FROM erp.d1_cashier_for_sale(sale)) THEN
        RAISE EXCEPTION 'Non-report actor read cashier';
      END IF;
    ELSE
      IF NOT EXISTS(SELECT 1 FROM erp.d1_cashier_for_sale(sale) c WHERE c.cashier_id = cashier)
        OR EXISTS(SELECT 1 FROM erp.d1_cashier_for_sale(outside_sale)) THEN
        RAISE EXCEPTION 'Cashier helper scope/identity mismatch';
      END IF;
      result := public.get_d1_report('sales',day,day,branch,NULL,cashier::text,'',1,25,'dimension',true);
      IF (result->>'total_count')::int <> 2
        OR EXISTS(SELECT 1 FROM jsonb_array_elements(result->'rows') j
          WHERE j->>'branch_id' <> branch::text OR j->>'cashier_id' <> cashier::text
          OR j->>'day' <> day::text OR j->>'cost' IS NOT NULL OR j->>'profit' IS NOT NULL)
        OR NOT EXISTS(SELECT 1 FROM jsonb_array_elements(result->'rows') j
          WHERE j->>'currency_code' = current_setting('d1.test.currency_a') AND (j->>'net')::numeric = 70)
        OR NOT EXISTS(SELECT 1 FROM jsonb_array_elements(result->'rows') j
          WHERE j->>'currency_code' = current_setting('d1.test.currency_b') AND (j->>'net')::numeric = 20) THEN
        RAISE EXCEPTION 'Native sales/returns/branch/cashier totals mismatch';
      END IF;
      page_one := public.get_d1_report('sales',day,day,branch,NULL,cashier::text,'',1,1,'currency',true);
      page_two := public.get_d1_report('sales',day,day,branch,NULL,cashier::text,'',2,1,'currency',true);
      IF page_one->>'total_count' <> '2' OR page_two->>'total_count' <> '2'
        OR jsonb_array_length(page_one->'rows') <> 1 OR jsonb_array_length(page_two->'rows') <> 1
        OR (page_one#>'{rows,0}') = (page_two#>'{rows,0}') THEN
        RAISE EXCEPTION 'D1 server pagination mismatch';
      END IF;
      BEGIN
        PERFORM public.get_d1_report('sales',day,day,outside_branch,NULL,'','',1,25,'dimension',true);
        RAISE EXCEPTION 'Outside branch admitted';
      EXCEPTION WHEN insufficient_privilege THEN NULL;
      END;
      IF actor = read_user THEN
        BEGIN
          PERFORM public.get_d1_report('valuation',NULL,NULL,branch,warehouse,'','',1,25,'dimension',true);
          RAISE EXCEPTION 'Cost hidden from non-cost actor';
        EXCEPTION WHEN insufficient_privilege THEN NULL;
        END;
        BEGIN
          PERFORM public.get_d1_report('profit',day,day,branch,NULL,'','',1,25,'dimension',true);
          RAISE EXCEPTION 'Profit exposed to non-cost actor';
        EXCEPTION WHEN insufficient_privilege THEN NULL;
        END;
      ELSE
        result := public.get_d1_report('valuation',NULL,NULL,branch,warehouse,'','',1,25,'currency',true);
        IF NOT EXISTS(SELECT 1 FROM jsonb_array_elements(result->'rows') j
            WHERE j->>'warehouse_id'=warehouse::text AND (j->>'valuation')::numeric = 40)
          OR NOT EXISTS(SELECT 1 FROM jsonb_array_elements(result->'rows') j
            WHERE j->>'valuation' IS NULL AND (j->>'incomplete')::int > 0) THEN
          RAISE EXCEPTION 'Valuation missing-cost state incorrect';
        END IF;
        result := public.get_d1_report('profit',day,day,branch,NULL,cashier::text,'',1,25,'currency',true);
        IF NOT EXISTS(SELECT 1 FROM jsonb_array_elements(result->'rows') j
            WHERE j->>'currency_code' = current_setting('d1.test.currency_a') AND (j->>'profit')::numeric = 50)
          OR NOT EXISTS(SELECT 1 FROM jsonb_array_elements(result->'rows') j
            WHERE j->>'currency_code' = current_setting('d1.test.currency_b')
              AND j->>'profit' IS NULL AND (j->>'net')::numeric=20 AND (j->>'incomplete')::int > 0) THEN
          RAISE EXCEPTION 'Native profit must preserve net while rejecting unknown/mixed cost';
        END IF;
        BEGIN
          PERFORM public.get_d1_report('valuation',NULL,NULL,NULL,central_warehouse,'','',1,25,'dimension',true);
          RAISE EXCEPTION 'Central warehouse admitted without scope';
        EXCEPTION WHEN insufficient_privilege THEN NULL;
        END;
      END IF;
    END IF;
    RESET ROLE;
  END LOOP;
END $test$;
ROLLBACK;

select '90 historical report fixtures and original assertions PASS; rolled back' as result;