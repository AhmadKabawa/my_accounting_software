# Product-first completion

## Screen Design Brief

| Surface and type | Data and access | Required Core composition | Optional features |
|---|---|---|---|
| Products, CRUD list; product detail and work panel, entity detail | Product rollups, lazy variant context, scope, module view/write and branch access | Current CrudListScreen and ProductLine; existing DetailPageTemplate and WorkPanelShell | Expansion and scoped actions apply; no parallel list or editor |
| Cost list and history, read-only lists | Product costs and grouped adjustment batches; costs.view; detail operations retain their module permissions | Existing CrudListScreen, ProductLine and date/product filters; history opens in the shared panel | Existing cards and drill-down apply; no mutation from history, export or bulk selection |
| Purchase details, composite document | Draft invoice, warehouse and saved variant lines; invoice and cost permissions | Existing invoice editor, ProductLineDocumentAdapter and matrix | Draft group editing and authorized cost action apply; posted records remain immutable |

Desktop: header and filters → grouped product table → optional expanded
variants or adjacent panel. Phone: header and filters → product cards/scoped
detail → same panel in a sheet. The invoice keeps identity and totals
outside its scrolling group editor. Core width and spacing determine
table/card/panel reflow at 360/600/900/1200 in RTL and LTR.

Keep loading, empty, denied, failed and partial data states on the owning
engine. Show unavailable server data with its retry state. Respect missing
financial values and never substitute zero. Place conditional operations
beside the scope they affect and reuse the active panel's dirty/save guard.
No recipe exception. Verify by source comparison now. Runtime, browser and CI
verification are outside this run at the owner's request.

## Initial review

1. High — release and role flags branch around the same authorized product
   screens, leaving different experiences across builds.
2. High — the cost screen's fallback exposes a raw variant list.
3. High — the cost panel blocks non-base currency even though B-77 defines a
   converted-impact preview. Keep the preview-before-execution requirement.

The barcode, unit and status panels retain the same product context. Each shows
scope selection, eligible changes out of all product variants, then the current
scoped rows. The primary action is one version-checked B-57 save. Barcode adds
missing internal codes, unit follows the product editor's protected-row rule,
and status excludes protected rows from deactivation. Scoped cards stack on
phones, with a scrollable body and persistent Core actions.

The pricing detail uses one ProductLine for the selected price list. The
collapsed line shows resolved groups and missing counts. Expanding it reveals
the current variant-price and applicable-rule editors. Group actions open the
existing pricing panel with the same list and exact variant IDs. Currency
partitions stay separate. The existing price-list and rule administration
routes still maintain their own configuration records.

The draft invoice matrix uses the existing cost and quantity layers. A Core
picker beside the quick-fill inputs scopes the cost to a saved color group or
all editable variants. Quantity keeps the all-variant fill and per-cell input.
The impact count describes the current cost scope and export still uses
positive quantities only.

The variant generator shows inherited price and cost under the selected
dimensions. A uniform value is selected automatically. A color or size
pattern exposes the applicable reference choices, with the same dimension
preselected when available. Missing or irregular values stay empty. The
product editor allows removing pending inheritance if needed. The atomic
save uses B-57 plus the authorized reference and exact new variant IDs.

## Backend status

Evidence refers to the test project `mgtkjmkaydqrugvhplci`.

| Request | Recorded status |
|---|---|
| B1 | Applied, atomic cost batch 32 |
| B2 | Applied per owner handoff, forward-only 41; no legacy value rewrite; full pricing and alert regression unverified |
| B3 | Applied, batch metadata 32 and grouped costs 40; price and stock writers are not fully instrumented |
| B4 | Applied, context 31; combined measurements overload 43 is pending |
| B5 | Owner handoff records cost/quantity activity through 40 and count through 42; named batch scope 45 is only evidenced as a file |
| B6 | Deferred, market cost disabled |
| B7 | Applied, catalog identity permission 30 |
| B8 | Applied, allowed price lists RPC; client uses the server contract |
| B9 | Applied to test according to the preflight deployment record |
| B-77 and B-78 | Applied according to the migration IDs in the backend contract; REST/JWT unverified |
| Matrix inheritance 49 | SQL and Flutter integration present locally; pending application and verification |

The price batch RPC's six-argument signature is present in the exported
test database migration `pr06_variant_price_source`. The cost batch signature
is documented as deployed in 32. Both default to enabled in the application.
No live database access was available in this run.

## Delivery status

- Sections 21–27: scope-based access, expanded facts, grouped costs and
  history, and purchase draft cost fill are wired locally.
- Stage 15: the resumable draft and financial form already exist. The matrix
  now resolves inheritance and sends references through atomic migration 49.
  Operational completion depends on deployments 46 and 49.
- Stage 16: barcode, unit and status use the existing B-57 atomic product
  save. Price grouping uses VariantRollupCalculator. Pricing rules remain
  linked to the active product, and groups open with exact variant IDs.
- NOT_VERIFIED: deployed schema state, B-57 scoped writes, REST/JWT, UI at
  runtime, automated tests, and CI. The worktree cannot write Git metadata.
- Local source verification: `dart analyze lib` completed with informational
  diagnostics and no analysis errors. `git diff --check` passed.
