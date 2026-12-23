# ADR 0012 — product-first rollups (CAT-10)

Date: 2026-12-22. Status: accepted design; implementation is partial and gated. Supersedes no printing contract.

## Decisions (M1–M5, §23, §26)

1. Persist variant-level rows; product identity is the list and selection unit. No schema change for product_variants or variant_costs.
2. Raw SKU list is exceptional: barcode scan result, explicit SKU report, or an exact variant stock document line (still grouped by product). Barcode/printing detail retains variant identity.
3. Profile defines the relevant measurement and editable contract. One engine computes value groups, additive quantities and status counts, separates currency/unit partitions, and retains missing values without guessing.
4. Closed product line is compact; expand lazily for authorized detail. Scope is independent of filtering and uses exact variant IDs. No per-product variant calls for closed index rows.
5. Display calculations are not write/valuation policies. Canonical RPCs retain server validation, idempotency, fiscal and permission effects.
6. Batch aggregate reads cap requests at 50 IDs. B9 uses branch/warehouse and measure access, and excludes unauthorized measures. B5 activity remains capability-gated until deployed and verified. Invalidate sensitive context on access or mutation; do not cache across sessions.
7. Cross-feature import guard and AGENTS override direct feature imports; shared catalog presentation may only be used by other features through a composition-root contract.

## Consequences

The product index and document, cost and pricing adapters share this design.
ProductLineProfile declares the measurements for a surface. Each adapter uses
the authorized data contract of its owning feature. The purchase draft matrix
reuses the document's complete atomic save contract. Product details request
B4 identity and B9 measurements in one scoped request via overload 43. The
overload is pending deployment to the test project.

No automatic release. Keep flags disabled until final CI, operational and responsive verification, then a single pilot role before all-role enablement.

See [Product line contract](../../ui/product_line.md), [CAT-10 decisions](../../design/specs/CAT-10_product_line_rollup.md), [B9](../../backend/pending_migrations/39_product_line_rollups.sql).
