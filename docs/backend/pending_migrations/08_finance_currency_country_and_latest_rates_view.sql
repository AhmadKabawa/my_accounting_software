-- S06 / ORG-04: currency issuing country and latest approved FX rates.
-- Pending only: do not apply to production as part of this task.
BEGIN;

ALTER TABLE public.currencies
  ADD COLUMN IF NOT EXISTS country_id bigint NULL
  REFERENCES public.countries(id);

CREATE INDEX IF NOT EXISTS ix_currencies_country_id
  ON public.currencies(country_id);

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

COMMENT ON COLUMN public.currencies.country_id IS
  'Issuing country for the currency; NULL for supranational currencies such as EUR.';
COMMENT ON VIEW public.v_latest_approved_exchange_rates IS
  'Latest approved exchange-rate record for each ordered currency pair.';

NOTIFY pgrst, 'reload schema';
COMMIT;
