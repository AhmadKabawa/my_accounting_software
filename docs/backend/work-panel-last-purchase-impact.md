# B2 — last purchase impact (read only, 2026-12-21)

Project identified: **test vaude store with claude** (`mgtkjmkaydqrugvhplci`). No production reads or writes. The calculation in `34_work_panel_last_purchase_cost_diff.sql` mirrors deployed `post_purchase_invoice`: line value rounded to four decimals, line discount, allocated invoice discount, per-unit rounding, stored exchange rate and final four-decimal rounding. The most recently posted invoice/line is chosen deterministically. This is a proposed after-state, not an applied change.

| Measure | Before | Proposed after |
|---|---:|---:|
| Non-null last purchase cost | 43 | 2 |
| Rows whose value would change | — | 41 |
| Stored value but no posted purchase | 41 | 0 |
| Last-purchase rule lines | 4 | 4 (data unchanged) |
| Active last-purchase rule lines | 3 | 3 (rule count unchanged; results may disappear/change) |

## Consumer audit

- Live function `erp.resolve_cost_basis` selects average or last (default COST_METHOD). `public.resolve_cost`, `erp.resolve_price_core`, `erp.price_alerts`, `public.get_product_rule_pricing`, `public.get_product_pricing`, and `public.set_variant_cost` depend on it. `erp.apply_purchase_cost` is the canonical purchase writer. No public SQL view directly referenced the column in the catalog scan. `set_model_cost` loops over all product variants and calls `set_variant_cost`.
- Client: `features/costs` CostEntry/CostsQuery/list; `catalog/products/details/pricing` model, repository, formatters, overview/table/summary; `details/shared/sales_units` filter/sort/summary calculator and cost sections. Several consumers fallback `averageCost ?? lastPurchaseCost` or count missing costs. That is not equivalent to a last-purchase pricing basis.
- Verification so far: source definitions and aggregate read-only query on the identified test schema. Actual effective price/alert comparison for every active price list and report not completed. The proposed correction would null 41 legacy values, so it is **not safe to apply before full regression evidence**. Do not use manual adjustments to synthesize last purchase values.

## NOT_VERIFIED / next checks

The [rollback-only B2 regression](reference_migrations/41_last_purchase_pricing_regression_tests.sql)
covers a resolved last-purchase rule and a fixed-price alert against a
last-purchase rule after a manual average-cost change. It has not been run
and requires both fixture types on the isolated test database.

Use `34_work_panel_last_purchase_cost_diff.sql` for row-level inspection in isolated test only; simulate `37_work_panel_separate_last_purchase_cost.sql` in a rollback transaction after recording `resolve_price`/rule-price/alerts and cost reports for every affected variant/list. Verify purchase after correction, same-value purchase, non-base FX, average valuation unchanged and journal balance. Verify report/price behavior when no last purchase exists. Inspect stored purchase timestamps and any returns/reversals. Only then apply migration to test, compare before/after, and subsequently enable the market-cost integration. The old market-cost Migration 14 must never be applied as written.
