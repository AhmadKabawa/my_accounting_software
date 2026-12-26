# B7 — Stock count adjustments (INV-03)

Routes: `/inventory/adjustments` (CRUD index), `/new` (composite document),
`/:id` (draft editor if editable; otherwise detail). Owner brief 2026-12-26;
S28. Data: stock_adjustments, stock_adjustment_items, inventory_balances
(on-hand, not available), active barcodes, stock_movements, permitted costs view.
Read: inventory.view/inventory.adjust/accounting.view and warehouse access;
write: inventory.adjust and warehouse operate. Pending atomic save and posting
guard must be deployed before merge; no live deployment authorized.

| Capability | Yes/No | Reason (one line) |
|---|---|---|
| Header count | Yes | Exact authorized server count. |
| Statistics/KPIs | Yes | ListQueryStats / ListStatsBar.standard: all, draft, posted originals, reversed. |
| Search | Yes | Number and notes before pagination. |
| Filters / clear chips | Yes | Warehouse entity picker, reason, status, reversal type, inclusive range and reset. |
| Sort | Yes | Date, number, status, stable id tie-break. |
| Paging / page-size | Yes | PagedListCubit with server paging. |
| Table | Yes | Number, date, warehouse, reason, count, state, creator. |
| Cards | Yes | Compact identity and status on narrow panes. |
| Grid | No | Record rather than visual asset. |
| View switching | No | One dataset; status is a filter. |
| Central field visibility | No | No approved policy; cost permission is access, not preference. |
| Mode persistence | Yes | CrudListScreen table/card modes. |
| Selection | No | No safe batch operation. |
| Bulk actions | No | Individual document mutations only. |
| Add / quick create | Yes | Authorized full-page document route. |
| Edit | Yes | DRAFT plus warehouse operate only. |
| Duplicate | No | Would repeat a count against stale stock. |
| Delete | Yes | DRAFT only, confirm and check warehouse operate. |
| Archive / activate / deactivate | No | No corresponding lifecycle. |
| Per-row actions | Yes | Open and permitted draft delete. |
| Export | No | Out of scope. |
| Printing | No | Out of scope. |
| Empty without filters | Yes | Engine empty state. |
| No results | Yes | Engine reset. |
| Loading | Yes | Engine and document loading, busy submission. |
| Error / retry / stale | Yes | Engine retry, preserve draft and counts on failure. |
| Refresh | Yes | On mutations and explicit balance refresh. |
| Branch/role access | Yes | Warehouse-scoped AccessSnapshot and actual RLS. |
| Currency/units | Yes | Quantities by unit; authorized posted movement costs only, saved currency. |
| Open detail | Yes | Stable id and original/reversal links. |
| Detail identity / status | Yes | AppDetailHeader, state, permitted reversal. |
| Detail sections / tabs | Yes | AppDetailFields, grouped lines and movement section; no tabs. |
| Related records / usage | Yes | Scoped original/reversal and stock movement links. |
| Breadcrumb / back | Yes | List parent, editor/detail stable route. |
| Confirmation + dirty | Yes | Confirm post/delete/reverse/warehouse change, unsaved guard. |
| Entity selection | Yes | CoreEntityPickerField scoped warehouse and product/category selection. |
| Responsive phone/tablet/desktop | Yes | Core page composition, cards, stable scan input. |
| RTL/LTR, language | Yes | Registered Arabic/English AppKeys. |
| Theme/density/accessibility | Yes | Design tokens, shared fields, text for difference sign. |
| Report period/totals/drill-down | No | Count cards only; no unsupported financial aggregation. |
| Wizard progress/resume | No | One continuous count. |

Editor layout: header → persistent scan → product groups and count inputs →
StickySummaryBar → guarded save/post actions. Desktop uses expanded variant
rows; phone uses product cards. Prefer this over a multi-step wizard because
counts span repeated scans and edits. The composite lines cannot use a flat
paged CRUD engine because the unsaved transaction is one variant-level snapshot;
the index remains on CrudListScreen. ProductLine/VariantMatrixEntry are reused
where their existing neutral contracts admit the stock-count measures. No new
Core list/picker/money engine. Blank means uncounted, zero counted. Server saves
on-hand snapshots; stale posting requires review and never auto-retries posting.
A lost save response reuses the same client UUID. Keep draft ID on post failure.
Do not request costs without costs.view, do not send cost in ordinary save.
Detail layout: identity → header fields → product groups → movement history
with links; movement currency is saved, never live converted. Reverse requires
reason and an original POSTED record.

Verification: atomic save/retry/concurrency/permission SQL tests (owner-run);
domain and repository tests, existing CI, responsive 360/600/900/1200 across
RTL/LTR and dark/light, 500-line document. Local Flutter unavailable; CI is
the build/test gate. Reviewer: owner, based on explicit supplied decisions.
