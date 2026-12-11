-- S06 / ORG-04: currency issuing country and latest approved FX rates.
-- Pending only: do not apply to production as part of this task.
BEGIN;

ALTER TABLE public.currencies
  ADD COLUMN IF NOT EXISTS country_id bigint NULL
  REFERENCES public.countries(id);

CREATE INDEX IF NOT EXISTS ix_currencies_country_id
  ON public.currencies(country_id);

-- Keep immutable identity/base-currency rules and active price-list dependencies
-- enforced by the database as well as by the UI pre-check.
CREATE OR REPLACE FUNCTION public.finance_currency_update_guard()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $finance_currency_update_guard$
BEGIN
  IF OLD.code IS DISTINCT FROM NEW.code THEN
    RAISE EXCEPTION USING ERRCODE = '23514',
      MESSAGE = 'Currency code is immutable after creation',
      CONSTRAINT = 'currencies_code_immutable';
  END IF;
  IF OLD.is_base IS DISTINCT FROM NEW.is_base THEN
    RAISE EXCEPTION USING ERRCODE = '23514',
      MESSAGE = 'Base currency flag is read only',
      CONSTRAINT = 'currencies_base_flag_immutable';
  END IF;
  IF OLD.is_base IS TRUE AND NEW.is_active IS FALSE THEN
    RAISE EXCEPTION USING ERRCODE = '23514',
      MESSAGE = 'Base currency cannot be deactivated',
      CONSTRAINT = 'currencies_base_currency_active';
  END IF;
  IF OLD.is_active IS TRUE AND NEW.is_active IS FALSE
     AND EXISTS (
       SELECT 1
       FROM public.price_lists AS pl
       WHERE pl.currency_id = OLD.id
         AND pl.is_active IS TRUE
     ) THEN
    RAISE EXCEPTION USING ERRCODE = '23514',
      MESSAGE = 'Currency is used by an active price list',
      CONSTRAINT = 'currencies_active_price_list_dependency';
  END IF;
  RETURN NEW;
END;
$finance_currency_update_guard$;

DROP TRIGGER IF EXISTS trg_finance_currency_update_guard ON public.currencies;
CREATE TRIGGER trg_finance_currency_update_guard
BEFORE UPDATE OF code, is_base, is_active ON public.currencies
FOR EACH ROW EXECUTE FUNCTION public.finance_currency_update_guard();

-- A server-owned projection guarantees one latest approved row per ordered pair.
CREATE OR REPLACE VIEW public.v_latest_approved_exchange_rates
WITH (security_invoker = true) AS
SELECT DISTINCT ON (er.from_currency_id, er.to_currency_id)
  er.id,
  er.from_currency_id,
  er.to_currency_id,
  er.rate,
  er.rate_date,
  er.source,
  er.note,
  er.is_approved,
  er.created_by,
  er.created_at
FROM public.exchange_rates AS er
WHERE er.is_approved IS TRUE
ORDER BY
  er.from_currency_id,
  er.to_currency_id,
  er.rate_date DESC,
  er.id DESC;

GRANT SELECT ON public.v_latest_approved_exchange_rates TO authenticated;

COMMENT ON FUNCTION public.finance_currency_update_guard() IS 'Protects immutable currency code/base flags and blocks deactivation while an active price list uses the currency.';
COMMENT ON COLUMN public.currencies.country_id IS
  'Issuing country for the currency; NULL for supranational currencies such as EUR.';
COMMENT ON VIEW public.v_latest_approved_exchange_rates IS
  'Latest approved exchange-rate record for each ordered currency pair.';

NOTIFY pgrst, 'reload schema';
COMMIT;
