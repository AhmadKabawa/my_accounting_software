-- PENDING / NOT APPLIED. Refuse destructive rollback of a posted closing.
BEGIN;
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM public.journal_entries WHERE source_type = 'YEAR_CLOSE') THEN
    RAISE EXCEPTION 'Posted year closing exists; retain uniqueness and review rollback with accounting owner';
  END IF;
END
$$;
DROP FUNCTION IF EXISTS public.post_year_closing(integer);
DROP FUNCTION IF EXISTS public.preview_year_closing(integer);
DROP FUNCTION IF EXISTS erp.assert_year_close_scope(integer);
DROP INDEX IF EXISTS public.ux_journal_year_close_once;
COMMIT;
