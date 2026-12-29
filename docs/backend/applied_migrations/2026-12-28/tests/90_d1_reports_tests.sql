-- Run only AFTER migration 90 on approved disposable test DB. No fixtures
-- created here: seed the isolated branches/warehouse/actors per tests.md.
BEGIN;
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
