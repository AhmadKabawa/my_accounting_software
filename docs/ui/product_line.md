# Product-first line contract (CAT-10)

See [ADR 0012](../architecture/ADR/0012-product-first-rollups.md) and [historical decisions](../design/specs/CAT-10_product_line_rollup.md).

## Current API

- `catalog/shared/domain/variant_rollup_calculator.dart`: exact authorized facts, grouped display values, exceptions, missing values, partitioned totals; no persistence policy.
- `catalog/shared/presentation/line/product_line_profile.dart`: allowed measures and intended detail treatment; not an access grant.
- `ProductLine`, `RollupChips`: closed identity and up to two value partitions, with a single server-count alert (stock before price). Null remains unknown; separate unit/currency partitions. Currency codes accompany B9/B78 monetary values using additive server projections (migration 51); no currency ID is shown as a label. The cost-list adapter preserves the same currency code from RPC 44.
- `DataRowExpansion<T>` in Core: owner controls stable expanded IDs; closed rows never invoke the detail builder. Selection, paging and filters remain owned by existing list engine.
- `ProductLineExpander`: lazy ProductContext and authorized B-78 facts. Cells, color and size headers toggle persisted IDs; a single permission-gated action bar passes these IDs to the work panel. Grid tiles disclose in a sheet/docked panel, never within the tile. Price/cost closing refreshes only that product's rollups without replacing the list or chosen measure.
- `ProductTaskLauncher.open`: composition-root port, not a feature-to-feature import. Null scope means all; empty is rejected. All actions share one compact identity, one close/submit footer and an anchored action menu. Cost/price tabs remain as shortcuts and switching confirms discarding dirty changes; the history tab is limited to currently supported and authorized cost activity. History-only mode never mounts the write panel. The preview is registered as an action and lazily mounts the same ProductVariantMatrix with the existing context; no eager measurement requests or extra per-variant reads.
- Price preview reads B-78 for the explicit list and exact target IDs. The entered amount and nominal same-currency difference are not a prediction of server rounding; a request for effective preview and price activity is recorded in BACKEND_REQUESTS. Any input change invalidates the preview.

- `ProductLineDocumentAdapter`: Core interface for authorized document lines with labeled quantity, unit price and total. Callers supply preformatted values in the document currency and own scope, calculation and persistence. Catalog provides identity layout and variant disclosure.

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
| Product index | price, quantity | lazy variant identity and authorized price, quantity and cost | B9 closed rows and B-78 expansion |
| Product details | price, quantity, accounting average | contextual task scoped to the returned variant IDs | page and sales-unit headers use [context overload 43](../backend/pending_migrations/43_product_details_rollup_context.sql); deployed on test; currency code included |
| Purchase document | quantities, invoice unit cost, warehouse | matrix | grouped read and one shared matrix for adding or editing, with uniform quantity/cost and optional color scope |
| Cost list | accounting average and last purchase, separately by currency | lazy variant cost rows | product paging through [RPC 44](../backend/pending_migrations/44_product_cost_page.sql); deployed on test; unavailable state retained for failure |
| Product pricing | resolved price for the selected list | grouped price with variant and rule details | opens the current pricing editor with the group's exact variant IDs |
| Stock count | quantity by unit | matrix | B7 via ProductLineDocumentAdapter.stockCountLine |
| Sales history and returns | permitted quantities and document values | saved line/variant disclosure | shared invoice line. Cross-variant grouping awaits stable sales product IDs |
| Purchase returns | selected quantity, unit cost and saved line value | expandable authorized product groups | group by existing product IDs and preserve unresolved line identities |
| POS | permitted sale prices and quantities | scoped variant picker | product-first catalog. Basket identity remains tied to the sale-item contract |

Do not treat invoice purchase amount as last-purchase or accounting cost. No unit/currency conversion is inferred. Printing/barcode operations retain variant detail. Do not group a page of raw SKU rows and pretend it represents a complete product.

Draft edits send the complete invoice line snapshot through the existing atomic
save RPC. Lines outside the edited product and warehouse, including inactive
variants outside the matrix, keep their original identifiers and amounts. The
dialog requires existing branch, purchase, warehouse and cost access.

All builds use module permissions for visibility. Batch history uses
branch-authorized RPCs and displays the named scope when returned.
See the [completion brief](../briefs/product-line-completion.md) for backend
deployment and verification status.

INV-04 uses a warehouse and variant row because the selected combination determines the disposal, supplier return or resale context. Its [reviewed brief](../briefs/damaged_inventory.md) and variant-row guard record the selection contract.
