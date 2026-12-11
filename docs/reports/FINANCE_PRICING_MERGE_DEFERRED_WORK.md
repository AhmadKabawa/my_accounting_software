# Finance + Pricing integration — deferred work and verification gaps

**Integration branch:** `integration/finance-pricing-vscode`  
**Target branch:** `vscode` (not merged; awaiting maintainer approval)  
**Source branches preserved:** `feat/finance-currencies-exchange-rates-vscode` and `feat/pricing-lists-rules-vscode`  
**Recorded:** 2026-12-11

## Completed in this integration

- Combined the currencies/exchange-rates feature with price lists/pricing rules without changing either source branch.
- Added the missing Pricing sidebar destination and connected both routes to the shell router:
  - `/pricing/price-lists`
  - `/pricing/price-rules`
- Registered pricing DI and localization keys in the composition root and key registry.
- Kept the finance migration as `08_finance_currency_country_and_latest_rates_view.sql`; renamed the pricing migration and its SQL test to sequence `09` to avoid the duplicate `08` number.
- Preserved the existing pricing and finance specifications and added route/sidebar regression coverage.

## Not completed — and why

### 1. Database migrations have not been applied

- Finance migration 08 and Pricing migration 09 are pending repository artifacts only.
- They change schema, triggers, indexes, functions, and a view. Applying them requires a confirmed target environment, review, backup, and an authorized database operator. No production or target-database write was performed by this integration.
- Before enabling the related workflows in an environment, apply both migrations in order and run their SQL checks. Pricing's preflight must confirm there is at most one existing default price list.

### 2. Finance exchange-rate trigger and authorization semantics are not verified

- The deployed body of `exchange_rate_guard()` was not available in the repository evidence. Therefore it is not safe to assert that approval/stop updates are allowed while ordinary edits/deletes are blocked.
- The effective RLS write policy allows either `fx.rate.manage` or `fx.rate.manual`; source-specific enforcement must be verified server-side. UI permission checks are not a security boundary.
- ERP06 behavior and the exact database-side enforcement for manual versus imported rates remain unverified. These require the actual function/trigger definitions and authenticated-role tests.

### 3. Currency rounding parity is not verified

- The body of `erp.round_currency` / `round_currency` was not available for comparison. The Flutter preview uses Core `Money` rounding, but exact parity (especially increment and UP/DOWN edge cases) must not be claimed until compared with the deployed SQL implementation.

### 4. Pricing permission tests and prerequisites remain open

- Pricing UI/Cubit checks are implemented, but a live JWT test matrix for `pricing.manage` and `costs.view` was not executed in this integration.
- The exact prerequisite reference `P-1` was not identifiable in the repository/PR material. The maintainer must supply the issue/PR/commit or confirm it is already present in `vscode`.
- The canonical `CAT-04` acceptance reference was not found. Product-owner acceptance or the canonical document is needed before claiming full traceability.

### 5. Known presentation/data limitations remain documented

- Exchange-rate `created_by` currently displays a shortened identifier rather than the user's display name; a reliable user-display join/source was not available.
- The pricing resolver's documented behavior includes ignoring `rounding_method`; the preview therefore does not model UP/DOWN. Changing this requires a backend contract change, not a cosmetic UI adjustment.
- Finance specification files still have parallel short/detailed variants (`FIN-01`/`FIN-CURRENCIES` and `FIN-02`/`FIN-EXCHANGE-RATES`). They were retained to avoid deleting or losing requirement detail during integration; reconcile them in a dedicated documentation cleanup.
- Manual browser/device visual verification has not been performed. Automated CI is required after integration, then a human visual pass should cover RTL/LTR and responsive layouts.

## Merge policy

- Do not merge this integration into `vscode` until the user/maintainer authorizes it.
- A green CI run proves the automated checks for the tested commit only; it does not prove live Supabase/RLS/trigger behavior or that pending migrations have been deployed.
