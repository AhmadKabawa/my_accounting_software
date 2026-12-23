# Product-first line contract (CAT-10)

See [ADR 0012](../architecture/ADR/0012-product-first-rollups.md) and [historical decisions](../design/specs/CAT-10_product_line_rollup.md).

## Current API

- `catalog/shared/domain/variant_rollup_calculator.dart`: exact authorized facts, grouped display values, exceptions, missing values, partitioned totals; no persistence policy.
- `catalog/shared/presentation/line/product_line_profile.dart`: allowed measures and intended detail treatment; not an access grant.
- `ProductLine`, `RollupChips`: closed identity and up to two measurement lines. Null remains unknown; separate unit/currency partitions.
- `DataRowExpansion<T>` in Core: owner controls stable expanded IDs; closed rows never invoke the detail builder. Selection, paging and filters remain owned by existing list engine.
- `ProductLineExpander`: requests one ProductContext when mounted; contextual launch uses explicit persisted variant IDs.
- `ProductTaskLauncher.open`: composition-root port, not a feature-to-feature import. Null scope means all; empty is rejected. History-only mode never mounts the write panel.

- `ProductLineDocumentAdapter`: Core interface for authorized invoice quantity and purchase unit cost; catalog implements the purchase profile, distinct from accounting costs.

## Adding a surface

1. Screen Design Brief: profile, permission and branch/warehouse context, editable vs read-only, real backend contract, 360/600/900/1200 RTL/LTR light/dark, loading/empty/error/partial/missing.
2. Select measure kinds in the profile; request only actual authorized data, not raw SKU lists to reconstruct every closed row.
3. For product catalogs, B9 aggregates <=50 products per request; render only returned measures. Use named groups only after loading actual measure facts.
4. Compose the line adapter with the existing Core table/card/grid or document editor. A cross-feature document adapter must use the composition root and a neutral Core contract; no import exception.
5. For edit actions, reuse VariantScope and canonical server RPCs, permission and confirmation. A group is not an implicit whole product; persistence remains variant-level.
6. Verify request count, no cost request without permission, exact scoped changes, responsive layout, and render/error states.

## Usage profiles and status

| Surface | Measures | Detail | Implementation |
|---|---|---|---|
| Product index | price, quantity | lazy variant identity | partial (no named group price facts yet) |
| Purchase document | quantities, invoice unit cost, warehouse | matrix | grouped read through Core adapter; draft editor pending |
| Cost list | accounting average and last purchase | measure grid | legacy list; scoped task overlay; grouped history cursor RPC |
| Price lists | resolved price per list | measure grid | pending |
| Stock count | quantity | matrix | future |
| Sales/POS/returns | permitted sale price/quantity | scoped variant picker | future |

Do not treat invoice purchase amount as last-purchase or accounting cost. No unit/currency conversion is inferred. Printing/barcode operations retain variant detail. Do not group a page of raw SKU rows and pretend it represents a complete product.

Release gates: `PRODUCT_ROLLUPS`, `PRODUCT_ACTIVITY`, `PRODUCT_WORK_PANEL` are off by default. B5 activity requires verified backend branch/warehouse authorization. No production migration or flag activation before CI and operational verification.
