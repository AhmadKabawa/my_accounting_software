# PRICE-FIX-1 — Implementation status

Original task base: `vscode` at `21e7b8de983004585241c51de4e529a640b72a20`
Synchronized latest `vscode`: `d2f2cfa27b2edd814e752706389b1c625cde050b` (merge commit `5caca170e351a4d50fba30e5390092cd482d4b8b`)
Working branch: `fix/pricing-cards-market-cost`
Status: implementation complete; verification remains. Keep Draft until CI and isolated SQL rollback tests pass.

## Implemented

- The 50×30 mm price-card HTML now selects compact typography and a shorter barcode area independently from the 70×50 mm layout. Name/variant/SKU/barcode regions can shrink, while price rows have `flex-shrink: 0` and remain unwrapped, so content pressure is absorbed above the prices.
- Added a worst-case compact-card unit test covering a long product name, compound color, barcode and two prices; it asserts the non-shrinking price rows and flexible barcode region.
- Migration 13 now refreshes `last_purchase_cost_at` on every UPDATE targeting `last_purchase_cost`, including same-value updates, and clears the timestamp when the new value is NULL.
- Migration 13 rollback test now exercises purchase → market observation → same-price purchase ordering and NULL clearing against existing fixtures. The update trigger uses `clock_timestamp()` so separate purchase events within one transaction remain ordered.
- Migration 14 introduces `erp.resolve_product_pricing_rule` as the shared winner selector. Every populated scope predicate must match. Its priority and scope precedence now mirror the live `resolve_price` ordering exactly. `get_product_rule_pricing` and `get_product_applicable_rules` use the shared winner/matching contract.
- Migration 14's guarded `resolve_price` source patch now routes rule selection through the shared selector and replaces its inline rounding-increment arithmetic with `erp.round_currency`.
- Migration 14 rollback tests now cover market-only last-purchase fallback, average-cost independence, manual-price invariance, and rule-preview parity with `resolve_price` under temporary UP rounding. The test restores all fixture changes with `ROLLBACK`.

## Implemented in the UI follow-up

- Price-card product name is now loaded independently from the `products` endpoint by `ProductPricingRepository` using a typed response model; the pricing cubit tracks loading/failure and exposes retry without blocking pricing data.
- The price-card dialog loads barcode records directly through `ProductBarcodesRepository`, not from a tab-published preview slice. Load failures have a dedicated retry state and cannot be reported as invalid copy counts. A widget regression test opens the dialog directly, confirms the repository load, and scans/removes a variant.
- Unknown scanned codes show a warning. Scanned variants are shown as removable selection chips.
- Price-card controls now use Core `AppChipSelect`, `AppTextField`, `AppSwitch`, `SearchableDropdown`, `AppButton`, `AppCard`, `AppText`, and `InlineBanner` components. A single-card visual preview is shown for the selected size.
- Market-cost entry now uses one add button and a scope selector (all, selected, color, size), replacing per-color/per-size add buttons.
- Market costs and history are shown in scrollable Core data tables. Money is formatted through `ProductPricingFormatters`; timestamps use `AppDateText`.
- The impact confirmation is now an estimated summary plus a horizontally scrollable table, rather than one message line per variant. The preview is explicitly labeled estimated because it is calculated in the client.

## Remaining verification

- SQL rollback scripts are authored but have not been executed against an isolated database after the pending migrations; the test project was inspected read-only only.
- The compact-card test asserts the generated CSS contract; an actual Chromium print-render screenshot has not been run in this session.
- The live `resolve_price` definition was inspected read-only in the test project. The migration patch is guarded against source drift, but the pending migration itself has not been applied or executed.

## Verification limitations

No local Flutter or PostgreSQL test environment was used. The Dart tests are being checked through GitHub Actions. SQL rollback scripts have not been executed in this work session. Chromium visual rendering has not been independently re-simulated. CI must be checked on the pull request; passing CI would not execute the pending SQL scripts against a database. No Supabase write, migration application, or live database mutation was performed.
