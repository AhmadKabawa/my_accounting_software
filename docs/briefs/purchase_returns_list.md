# Purchase returns index

`/purchasing/returns` · CRUD index. The engine owns pagination, loading, retry, empty and filtered-empty states.
The source is `purchase_returns` with invoice, supplier, branch and currency references. Show the document
number, original invoice, supplier, branch, date, settlement and status. Show the posted subtotal in its
original currency with costs.view. A draft has no posted amount.

| Capability | Decision | Contract |
|---|---|---|
| Search and sort | Yes | Document number; return date or number with ID tie-break |
| Summary | Yes | Exact server counts for all, draft and posted, under the other filters |
| Filters | Yes | Status, supplier, branch, settlement and date, preserved in the URL |
| Display modes | Yes | Engine table and phone cards |
| Create and open | Yes | Create requires purchasing.return, costs.view and operating scope. Open requires scoped read |
| Bulk, copy, delete and export | No | Document lifecycle and backend scope |

Core uses CrudListScreen, CrudDataSection, ListQueryStats, AppDateRangeField, entity pickers and saved money display.
Both layouts follow breadcrumb → counts → toolbar → results. Verify 360, 600, 900 and 1200, both directions and themes.
