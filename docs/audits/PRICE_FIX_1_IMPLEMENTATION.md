# PRICE-FIX-1 — Implementation status

Base: `vscode` at `21e7b8de983004585241c51de4e529a640b72a20`
Working branch: `fix/pricing-cards-market-cost`
Status: partial implementation; do not merge until the remaining items below are completed and verified.

## Implemented

- The 50×30 mm price-card HTML now selects compact typography and a shorter barcode area independently from the 70×50 mm layout. Price rows reserve their own space and remain unwrapped.
- Added a worst-case compact-card unit test covering a long product name, compound color, barcode and two prices.
- Migration 13 now refreshes `last_purchase_cost_at` on every UPDATE targeting `last_purchase_cost`, including same-value updates, and clears the timestamp when the new value is NULL.
- Migration 13 rollback test now exercises purchase → market observation → same-price purchase ordering and NULL clearing against existing fixtures. The update trigger uses `clock_timestamp()` so separate purchase events within one transaction remain ordered.
- Migration 14 introduces `erp.resolve_product_pricing_rule` as the shared winner selector. Every populated scope predicate must match. Its priority and scope precedence now mirror the live `resolve_price` ordering exactly. `get_product_rule_pricing` and `get_product_applicable_rules` use the shared winner/matching contract.
- Migration 14's guarded `resolve_price` source patch now routes rule selection through the shared selector and replaces its inline rounding-increment arithmetic with `erp.round_currency`.
- Migration 14 rollback tests now cover market-only last-purchase fallback, average-cost independence, manual-price invariance, and rule-preview parity with `resolve_price` under temporary UP rounding. The test restores all fixture changes with `ROLLBACK`.

## Not yet implemented

- Price-card dialog still reads product name and barcodes from lazily published preview slices. It has not yet been changed to load barcodes directly through `ProductBarcodesRepository` or to use an independent product-name data source.
- Barcode scan misses still need a user-visible warning and a removable scanned-variant list.
- The price-card dialog still contains raw Flutter dropdown, text-field, checkbox-list and text widgets; the requested Core component conversion and visual single-card preview remain outstanding.
- The market-cost section still has per-color/per-size add actions and per-variant text rows. The single range selector, structured scrollable table, Core money/date formatting and estimated-impact summary/table remain outstanding.
- These SQL behavior scripts are authored but have not been executed against an isolated database after the pending migrations; the test project was inspected read-only only.
- The live `resolve_price` definition was inspected read-only in the test project. The migration patch is guarded against source drift, but the pending migration itself has not been applied or executed.

## Verification limitations

No local Flutter or PostgreSQL test environment was used. The Dart tests and SQL rollback scripts have not been executed in this work session. CI must be checked on the pull request; passing CI would not execute the pending SQL scripts against a database. No Supabase write, migration application, or live database mutation was performed.
