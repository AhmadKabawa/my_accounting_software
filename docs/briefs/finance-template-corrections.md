# Finance template corrections — existing CRUD routes

Scope: `/finance/banks`, `/finance/banks/:id/accounts`, `/finance/categories-reasons`, `/finance/cashboxes`, `/finance/cashboxes/:id/currencies`, `/finance/accounts`. Existing entity fields and backend contracts remain as described in the linked finance briefs. No new delete RPC or permission is assumed.

- Header/count, search, server pagination/sort, table/cards, saved view mode, loading/error/empty states: retain existing approved per-screen capabilities.
- Banks and categories/reasons: standard add/edit/status flows, write grants only; read-only account navigation retained. Delete remains visible with explicit backend-contract or permission reason; no unsafe delete callback.
- Bank accounts: standard add/edit/status where parent and branch scope permit; preserve immutable references. No deletion. Use shared finance breadcrumb with parent navigation.
- Categories/reasons: query-owned view selector inside toolbar, preserve search/page size, clear incompatible filters/sort on kind change; independent status/applies-to/payment-type filters, server totals per dimension. No financial-account picker.
- Cashboxes: retain scoped write policy, shared picker for currency with real labels and historical values; child breadcrumb navigates to parent. No changes to balance, copies, bulk, grid, exports or printing (not approved for these lists).
- Core: additive toolbar selector slot and scoped status policy; existing defaults unchanged. No centralized breadcrumb redesign.
- Verification: existing responsive/access/editor tests plus targeted query, permission and toolbar regression coverage; CI full suite. Live RLS and real-device visual review remain separate.

Backend decision required: BanksRepository and FinanceMasterRepository provide no delete operation or authoritative usage/canDelete policy. Retain the disabled option and localized reason until an atomic server delete with dependency checks and RLS is specified and verified. Do not infer safety from a page of visible records.

Status confirmation is retained in both directions. Counts remain exact server totals per kind and dimension (not page counts); selecting a card affects only its dimension.

Top-level finance breadcrumbs include a Home link to the registered Home route; nested bank and cashbox lists retain their direct parent link. The Finance segment is descriptive because no finance hub route exists.
