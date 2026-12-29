-- ACC-01 proposal only; NOT applied.
-- Review against the current erp.gl_account_guard and RLS before deployment.
-- Serialize hierarchy mutations so opposing parent changes cannot both pass.
-- A privileged, fixed-search-path function is necessary to inspect all ancestors
-- independent of caller visibility. It does not expose ancestor data.
CREATE OR REPLACE FUNCTION erp.acc01_guard_gl_parent_cycle()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  PERFORM pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('erp.gl_accounts.hierarchy', 0)
  );
  IF NEW.parent_id IS NULL THEN
    RETURN NEW;
  END IF;
  IF EXISTS (
    WITH RECURSIVE ancestors(id, parent_id) AS (
      SELECT a.id, a.parent_id
      FROM public.gl_accounts a
      WHERE a.id = NEW.parent_id
      UNION
      SELECT a.id, a.parent_id
      FROM public.gl_accounts a
      JOIN ancestors p ON a.id = p.parent_id
    )
    SELECT 1 FROM ancestors WHERE id = NEW.id
  ) THEN
    RAISE EXCEPTION USING ERRCODE = 'ERP14',
      MESSAGE = 'GL_PARENT_CYCLE';
  END IF;
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION erp.acc01_guard_gl_parent_cycle() FROM PUBLIC;
CREATE TRIGGER acc01_guard_gl_parent_cycle
BEFORE INSERT OR UPDATE OF parent_id ON public.gl_accounts
FOR EACH ROW EXECUTE FUNCTION erp.acc01_guard_gl_parent_cycle();

-- Acceptance (not run): root and valid move, self, indirect cycle, two sessions
-- opposing moves, legacy data validation, RLS users. Review concurrency under
-- supported isolation levels; deployment requires owner/backend approval.
-- Rollback: DROP TRIGGER acc01_guard_gl_parent_cycle ON public.gl_accounts;
-- DROP FUNCTION erp.acc01_guard_gl_parent_cycle();
