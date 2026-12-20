# Recipe — read-only list / history

[Classify](../screen_type_decision.md) · [Complete the Brief](../screen_capabilities.md) · [Layout](../layout_rules.md)

## Required

- [ ] Establish append-only/read-only semantics and server-scoped view permission. Do not reuse a management permission as proof of read access; query only authorized branches/entities.
- [ ] Use CrudListScreen + CrudListConfig + CrudDataSection; PagedQuery and PagedListCubit own search/filters, stable sorting and paging. Explicitly set CrudCapabilities(showAddAction: false, showRowActions: false, duplicate: false, bulkSelection: false). Omit flows/bulk if there are no mutations. If there is a permitted read-only row link, configure onRowTap or a specific extraRowActions entry.
- [ ] Header/breadcrumb and readable row identity; date/time, actor and action/result only when in the audit contract; show loading, retry, empty vs no matching results and stale-data warning.
- [ ] Use table and a readable phone alternative; make filter labels/active chips match query. Keep status/amount formatting consistent.
- [ ] Verify access scope, read-only action omission, order, paging, long audit values, all visual states.

## Optional — decide before implementing

- Date range, actor, reference/branch/type filters if users actually investigate those attributes; provide server query support.
- Count/summary if meaningful within scope; export/print only when approved and permission/data masking are defined. Link to source record if the user can still read it.

## Prohibited

- Edit/delete/duplicate of audit rows, fake filter, raw AppDataView-only list, direct ListPageTemplate page or a fallback that leaks historical records.
- Do not treat immutability as a reason to bypass the engine.

## Evidence

[PurchaseInvoicesScreen](../../../lib/app/features/purchasing/invoices/presentation/pages/purchase_invoices_screen.dart) and its config provide a read-only list engine example with navigation. [CostsHistoryScreen](../../../lib/app/features/costs/presentation/costs_history_screen.dart) uses AppPageBody + AppDataView independently: migrate in a separate task; do not copy the standalone implementation.
