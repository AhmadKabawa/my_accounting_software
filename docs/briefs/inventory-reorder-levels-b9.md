# B9 — Reorder levels (CAT-09)

Owner brief 2026-12-26. Base B7 6661866e5: push and PR CI passed.
Route: /inventory/reorder-levels; warehouse context from the low-stock tab.
Read inventory.view and accessible warehouse. Manage catalog.manage, operating
warehouse, desktop/web; phone read-only. Purchase proposal purchasing.create,
subject to the receiving form's existing access checks. No displayed costs.
Migration 56 is reserved; never apply to a live database without owner consent.

| Capability | Yes/No | Reason |
|---|---|---|
| Header count / KPIs | Yes | Exact warehouse-scoped server counts; filterable. |
| Search | Yes | Product, SKU, barcode before paging. |
| Filters / clear | Yes | Category, color, size, state; required warehouse. |
| Sort / paging | Yes | Product, available, shortage; stable variant tie-break. |
| Table / cards | Yes | Core CRUD table, narrow read-only cards. |
| Grid / view switching | No | One dataset; not a visual asset. |
| Field visibility | No | Required stock and level measures. |
| Selection / bulk | Yes | Set levels and propose purchase, with independent permission. |
| Create / edit / delete | Yes | Inline levels; both blank removes existing level with approval. |
| Duplicate | Yes | Copy from authorized warehouse, preview missing-only/replace. |
| Archive / per-row actions | No | No level lifecycle or separate detail. |
| Export / print | No | Out of scope. |
| Empty / no results / loading | Yes | Core CRUD states. |
| Error / retry / stale / refresh | Yes | Retain pending edits and report partial writes honestly. |
| Branch / role | Yes | Authorized warehouse and server policies. |
| Currency / units | Yes | Quantity only; no cost requests or rendering. |
| Detail / related records | No | Inline editing, not a document detail. |
| Confirmation / dirty | Yes | Stable save/discard; navigation and warehouse guards. |
| Entity selection | Yes | Existing Core picker and scoped warehouse. |
| Responsive / RTL / LTR | Yes | Arabic/English; 360/900/1200. |
| Theme / density / accessibility | Yes | Existing components, keyboard focus and status text. |
| Reporting / wizard | No | Operational grid; not a report or multistep flow. |

Use the existing CrudListScreen and table cell builder; no duplicate engine,
picker or currency component. Warehouse is mandatory. Draft changes survive
filters/pages and remain until saved/discarded. Non-negative quantities with
zero valid; a blank minimum with nonblank reorder quantity is invalid.
Single atomic upsert request; deletes separate, preserve failed changes.
Copy stages additions/changes after a preview, never writes automatically.
Purchase proposal uses a neutral port and explicit receiving warehouse; no
supplier or price guessed and no automatic save. Quantity = reorder quantity
when present, otherwise positive minimum minus available minus incoming.
Migration 56 restores zero-balance variants in low stock without dropping or
changing existing columns or grants and adds a paginatable warehouse/variant
view. Existing backend catalog.manage write policy does not constrain warehouse;
UI does, and backend hardening is a separate owner decision.

Verification: unit/repository/UI tests, RTL/LTR breakpoints, CI, migration
rollback and isolated SQL tests. Target branch feat/b9-reorder-levels; shared
registrations additive in a separate commit. No modifications to B7 or B6.

### CI correction

- Preserve the CAT-09 warehouse/variant identity as a narrowly reviewed raw SKU list: unlike a catalog rollup, every row edits its own independent thresholds. The existing guard still rejects every other unreviewed variant-keyed CRUD list.
- Labelled toolbar operations wrap outside the compact search input group. Keep inline editors and pinned identity; no feature removal. Device permission is resolved by Core platform capability.
- Purchase proposals retain the established strictly positive unit-cost rule: the regression test asserts blank and zero are rejected, then verifies an explicitly entered positive cost succeeds.
