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
ROLLBACK;
