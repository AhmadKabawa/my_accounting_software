-- B-71 | test vaude store with claude, mgtkjmkaydqrugvhplci
-- PostgreSQL 17. Existing trusted write routines are SECURITY DEFINER, owner postgres,
-- and call erp.sys_begin() before the status write (post_payment via erp.post_payment_core).
-- Do not modify existing guards/checks, accounting operations, RLS or table DML ACLs.

ALTER TABLE public.payments ALTER COLUMN status SET DEFAULT 'DRAFT';

-- Existing invoker helper has implicit PUBLIC EXECUTE. All discovered callers
-- are postgres-owned SECURITY DEFINER routines; no client needs this helper.
REVOKE EXECUTE ON FUNCTION erp.sys_begin() FROM PUBLIC, anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION erp.b71_guard_document_status()
RETURNS trigger
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path TO ''
AS $function$
DECLARE
  v_column text := TG_ARGV[0];
  v_new text := to_jsonb(NEW) ->> v_column;
  v_old text;
BEGIN
  IF TG_OP = 'UPDATE' THEN
    v_old := to_jsonb(OLD) ->> v_column;
    IF v_new IS NOT DISTINCT FROM v_old THEN
      RETURN NEW;
    END IF;
  ELSIF v_new = 'DRAFT' THEN
    RETURN NEW;
  END IF;

  -- The transaction-local GUC alone is not proof of a trusted call: arbitrary
  -- SQL can set a custom GUC. An invoker trigger sees the effective role of
  -- the DML statement. All discovered legitimate status writers run as postgres.
  -- A JWT SUPER_ADMIN is still the database role authenticated, not postgres.
  IF current_user = 'postgres' AND erp.sys_active() THEN
    RETURN NEW;
  END IF;

  PERFORM erp.raise_err('ERP02', 'DOC_BAD_TRANSITION',
    format('لا يُغيَّر وضع المستند (%s) مباشرةً؛ استخدم دالة العملية الموثوقة', TG_TABLE_NAME),
    format('operation=%s;column=%s;old=%s;new=%s', TG_OP, v_column,
           coalesce(v_old, '<none>'), coalesce(v_new, '<null>')));
  RETURN NEW;
END
$function$;

REVOKE EXECUTE ON FUNCTION erp.b71_guard_document_status() FROM PUBLIC, anon, authenticated, service_role;

-- Alphabetically before the existing guards, so direct transitions consistently
-- return ERP02. Existing guards still enforce valid transitions and immutability.
CREATE TRIGGER trg_b71_status_context BEFORE INSERT OR UPDATE OF status
ON public.payments FOR EACH ROW EXECUTE FUNCTION erp.b71_guard_document_status('status');
CREATE TRIGGER trg_b71_status_context BEFORE INSERT OR UPDATE OF doc_status
ON public.purchase_invoices FOR EACH ROW EXECUTE FUNCTION erp.b71_guard_document_status('doc_status');
CREATE TRIGGER trg_b71_status_context BEFORE INSERT OR UPDATE OF status
ON public.purchase_returns FOR EACH ROW EXECUTE FUNCTION erp.b71_guard_document_status('status');
CREATE TRIGGER trg_b71_status_context BEFORE INSERT OR UPDATE OF status
ON public.stock_transfers FOR EACH ROW EXECUTE FUNCTION erp.b71_guard_document_status('status');
