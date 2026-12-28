-- PENDING / NOT RUN. Run on a disposable integration database after applying 62.
-- Tests are transaction-scoped. Do not use production data.
BEGIN;

DO $$
BEGIN
  IF has_function_privilege('anon', 'public.preview_year_closing(integer)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.post_year_closing(integer)', 'EXECUTE')
     OR NOT has_function_privilege('authenticated', 'public.post_year_closing(integer)', 'EXECUTE')
     OR NOT has_function_privilege('authenticated', 'public.preview_year_closing(integer)', 'EXECUTE') THEN
    RAISE EXCEPTION 'Unexpected year-closing ACL';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_indexes
      WHERE schemaname = 'public' AND indexname = 'ux_journal_year_close_once'
        AND indexdef LIKE 'CREATE UNIQUE INDEX%') THEN
    RAISE EXCEPTION 'Missing duplicate guard';
  END IF;
END $$;

-- No actor and no permission: calls fail without creating a journal.
SELECT set_config('request.jwt.claim.sub', '', true);
SELECT set_config('request.jwt.claims', '{}', true);
DO $$
BEGIN
  BEGIN
    PERFORM public.preview_year_closing(2098);
    RAISE EXCEPTION 'Expected denied preview';
  EXCEPTION WHEN SQLSTATE 'ERP16' THEN NULL;
  END;
  BEGIN
    PERFORM public.post_year_closing(2098);
    RAISE EXCEPTION 'Expected denied post';
  EXCEPTION WHEN SQLSTATE 'ERP16' THEN NULL;
  END;
END $$;

-- Integration fixture contract (use the project's provisioned authenticated
-- global accounting.post actor; no fabricated UUIDs).
-- 1. Prepare year with posted revenue credit 100, expense debit 60, plus
--    fully reversed sale and its posted reversal. All days locked; next Jan 1 OPEN.
-- 2. Preview returns net revenue -100, expense +60 and excludes the reversal pair.
-- 3. Post returns a POSTED, global journal dated Jan 1 with debit revenue 100,
--    credit expense 60, credit retained earnings 40. Assert sum(debit_base)
--    equals sum(credit_base); one source_type/year row.
-- 4. A repeated or concurrent call must fail 23505 with no additional rows.
-- 5. Missing/inactive retained mapping, draft entry, gap/overlap, locked next
--    period, branch-restricted caller: assert rejection and unchanged counts.
-- 6. Net-zero result with nonzero accounts: balanced closing without zero line.
-- 7. Prior YEAR_CLOSE in new-year opening period excluded from preview.
-- 8. Repeat with real JWT/RLS through REST before approval.
-- Before running this script set the fixture year and actor UUID in session
-- settings acc.year_closing_test_year / acc.year_closing_test_actor.
-- Fixture must be isolated and match (1) exactly.
DO $$
DECLARE
  v_year integer := current_setting('acc.year_closing_test_year')::integer;
  v_actor uuid := current_setting('acc.year_closing_test_actor')::uuid;
  v_id bigint;
  v_before bigint;
  v_revenue numeric;
  v_expense numeric;
  v_debit numeric;
  v_credit numeric;
  v_retained numeric;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', v_actor::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', v_actor, 'role', 'authenticated')::text, true);
  SELECT sum(net_debit_base) FILTER (WHERE account_type = 'REVENUE'),
         sum(net_debit_base) FILTER (WHERE account_type = 'EXPENSE')
    INTO v_revenue, v_expense FROM public.preview_year_closing(v_year);
  IF v_revenue IS DISTINCT FROM -100 OR v_expense IS DISTINCT FROM 60 THEN
    RAISE EXCEPTION 'Wrong fixture preview: revenue %, expense %', v_revenue, v_expense;
  END IF;
  SELECT count(*) INTO v_before FROM public.journal_entries
    WHERE source_type = 'YEAR_CLOSE' AND source_id = v_year;
  IF v_before <> 0 THEN RAISE EXCEPTION 'Fixture already closed'; END IF;
  v_id := (public.post_year_closing(v_year)->>'journal_id')::bigint;
  IF NOT EXISTS (SELECT 1 FROM public.journal_entries WHERE id = v_id
    AND status = 'POSTED' AND branch_id IS NULL AND entry_date = make_date(v_year + 1, 1, 1)
    AND source_type = 'YEAR_CLOSE' AND source_id = v_year) THEN
    RAISE EXCEPTION 'Missing posted global closing';
  END IF;
  SELECT sum(l.debit_base), sum(l.credit_base),
    sum(l.credit_base-l.debit_base) FILTER (WHERE m.gl_account_id IS NOT NULL)
    INTO v_debit, v_credit, v_retained
    FROM public.journal_entry_lines l
    LEFT JOIN public.gl_account_mappings m ON m.gl_account_id = l.gl_account_id
      AND m.mapping_key = 'RETAINED_EARNINGS' AND m.branch_id IS NULL
    WHERE l.journal_entry_id = v_id;
  IF v_debit IS DISTINCT FROM 100 OR v_credit IS DISTINCT FROM 100
     OR v_retained IS DISTINCT FROM 40 THEN
    RAISE EXCEPTION 'Closing is not balanced or retained earnings is wrong';
  END IF;
  BEGIN
    PERFORM public.post_year_closing(v_year);
    RAISE EXCEPTION 'Duplicate closing unexpectedly succeeded';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;
  IF (SELECT count(*) FROM public.journal_entries
    WHERE source_type = 'YEAR_CLOSE' AND source_id = v_year) <> 1 THEN
    RAISE EXCEPTION 'Duplicate closing row';
  END IF;
END $$;
ROLLBACK;
