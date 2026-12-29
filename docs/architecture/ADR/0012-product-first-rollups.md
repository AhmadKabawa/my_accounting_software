# ADR 0012 — product-first rollups (CAT-10)

Date: 2026-12-22. Status: accepted design, implementation tracked in the product-line brief.

## Decisions (M1–M5, §23, §26)

1. Persist variant-level rows; product identity is the list and selection unit. No schema change for product_variants or variant_costs.
2. Raw SKU list is exceptional: barcode scan result, explicit SKU report, or an exact variant stock document line (still grouped by product). Barcode/printing detail retains variant identity.
3. Profile defines the relevant measurement and editable contract. One engine computes value groups, additive quantities and status counts, separates currency/unit partitions, and retains missing values without guessing.
4. Closed product line is compact; expand lazily for authorized detail. Scope is independent of filtering and uses exact variant IDs. No per-product variant calls for closed index rows.
5. Display calculations are not write/valuation policies. Canonical RPCs retain server validation, idempotency, fiscal and permission effects.
6. Batch aggregate reads cap requests at 50 IDs. B9 excludes unauthorized measures and respects branch and warehouse access. Closed rows use B9, and expanded rows may request B-78. Missing endpoints use the existing unavailable state. Invalidate sensitive context on access or mutation.
7. Cross-feature import guard and AGENTS override direct feature imports; shared catalog presentation may only be used by other features through a composition-root contract.

## Consequences

The product index and document, cost and pricing adapters share this design.
ProductLineProfile declares the measurements for a surface. Each adapter uses
the authorized data contract of its owning feature. The purchase draft matrix
reuses the document's complete atomic save contract. Product details request
B4 identity and B9 measurements in one scoped request via overload 43. The
overload is pending deployment to the test project.

All builds use module permissions for visibility. Operational verification
and deployment of the pending backend contracts are separate from visibility.

See [Product line contract](../../ui/product_line.md), [CAT-10 decisions](../../design/specs/CAT-10_product_line_rollup.md), [B9](../../backend/reference_migrations/39_product_line_rollups.sql).
