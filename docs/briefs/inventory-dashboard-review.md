# Inventory report review · PR 437

| Check | Implementation / evidence |
|---|---|
| Entry | Branch 9, explicit overview replaces the implicit sidebar item. InventoryScope.read filters the child, branchRootChild sends other grants to the first authorized record list. |
| Scope | AccessCubit readiness, snapshot and branch key the subtree. Each selection owns a new Cubit. Cancellation and per-section versions reject late replies. Missing branches and unrecognized warehouse IDs issue no reads. |
| Freshness | Each independent statement carries server time. Old numbers are removed on refresh or failure. A failed refresh keeps only the last successful timestamp. Activity period only reloads activity. Refresh after external edits. No polling, persistent cache or end-of-day interpretation. |
| Responsive | Single DashboardTemplate scroll, token-sized wrapping tiles, natural-height location cards, follow-up columns, inline daily range chips. No chart of partial movement data. |
| Navigation | /inventory?branch=…&warehouse=…&metric=… reads the same metric population, 20 per page. Warehouse 0 means authorized local sites. A product opens one matching warehouse and product, never a synthetic cross-site balance. Reorder uses B9 warehouse/product. |
| Activity links | Warehouse and variant are passed to history. History does not inherit the activity period. Supported references open transfer, stock adjustment, purchase or purchase return with existing access checks. Other references are shown as data. |
| Operations | No posting, valuation, editing, document creation or action eligibility inferred. A transfer with one hidden endpoint is excluded. Stockout assortment uses existing balance or effective reorder evidence. No unassigned catalog cross-product. |
| Failure | Four section reads, independent retry. Unavailable data never supplies zero. An obsolete warehouse assignment may cause a denied section until access is refreshed. |
| Tests | stock_dashboard_test.dart exercises access, late completion, period, metric links and the five-size bilingual light/dark matrix. Flutter artifacts use the project evidence helper. CI outcomes and screenshots belong to the PR for its actual head. |
| Database | Disposable runner uses a minimal schema, authenticated role, simulated permission predicates, effective levels, counts vs paged IDs, mixed units, reservation, repeated transfer lines, overrides, inaccessible locations and rollback. See test/backend/inventory_dashboard_fixture.sql. |
| Outstanding environment checks | Real JWT/RLS, production-scale EXPLAIN, native Windows, physical touch devices and assistive technology remain unverified. No persistent migration was run. |

Deployment dependency: approve and validate migration 150 separately before enabling the feature in a deployed client.

## Flutter captures

[Run 53033116108](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/53033116108) passed the rollback fixture and the dedicated Flutter suite. The test-only reader supplies sample values. All 20 PNGs were generated. Visual review prompted wider queue columns at tablet widths. The subsequent commit applies the formatter to touched code and preserves representative captures.

[Desktop RTL](inventory-dashboard/inventory-1366-true-false.png) · [Tablet LTR](inventory-dashboard/inventory-900-false-true.png) · [Phone RTL](inventory-dashboard/inventory-360-true-true.png)

### Complete image matrix

Each file name ends with width, RTL and dark-mode flags. The images are unmodified Flutter test renders.

| Width | Arabic light | Arabic dark | English light | English dark |
|---|---|---|---|---|
| 360 | [PNG](inventory-dashboard/inventory-360-true-false.png) | [PNG](inventory-dashboard/inventory-360-true-true.png) | [PNG](inventory-dashboard/inventory-360-false-false.png) | [PNG](inventory-dashboard/inventory-360-false-true.png) |
| 600 | [PNG](inventory-dashboard/inventory-600-true-false.png) | [PNG](inventory-dashboard/inventory-600-true-true.png) | [PNG](inventory-dashboard/inventory-600-false-false.png) | [PNG](inventory-dashboard/inventory-600-false-true.png) |
| 900 | [PNG](inventory-dashboard/inventory-900-true-false.png) | [PNG](inventory-dashboard/inventory-900-true-true.png) | [PNG](inventory-dashboard/inventory-900-false-false.png) | [PNG](inventory-dashboard/inventory-900-false-true.png) |
| 1200 | [PNG](inventory-dashboard/inventory-1200-true-false.png) | [PNG](inventory-dashboard/inventory-1200-true-true.png) | [PNG](inventory-dashboard/inventory-1200-false-false.png) | [PNG](inventory-dashboard/inventory-1200-false-true.png) |
| 1366 | [PNG](inventory-dashboard/inventory-1366-true-false.png) | [PNG](inventory-dashboard/inventory-1366-true-true.png) | [PNG](inventory-dashboard/inventory-1366-false-false.png) | [PNG](inventory-dashboard/inventory-1366-false-true.png) |
