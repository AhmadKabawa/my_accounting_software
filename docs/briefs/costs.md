# Screen Design Brief · Costs and cost change history

## Costs · `/pricing/costs`

CRUD migration for existing variant costs. `variant_costs` provides variant/product identity, SKU, variant label, average cost, nullable last purchase cost, currency metadata and modification timestamp. `CostsQuery` supports product/SKU search and currency ID. The list requires `costs.view`. Standard variant edit and the model edit action require `costs.manage` and use the existing server-validated adjustment dialog. Show the read-only notice once per screen. Link to history from the toolbar.

## Cost change history · `/pricing/costs/history`

Read-only migration for `cost_adjustments`. Show the event timestamp, target name or ID, target type, previous/new base cost, entered cost and currency, and reason. The current repository does not return actor names. Retain the existing target-type and inclusive date filters. Use the app's business timezone consistently for the audit timestamp and date boundaries. Keep the existing server access via `costs.view` and RLS.

## Implementation and review

Use Brands for the typed `CrudListScreen`, `CrudListConfig`, `CrudDataSection` composition, query chips, row flows and view modes. Reuse shared date, money, picker, breadcrumb and action components. Cost edits retain the existing preview/save RPCs. No template exception. Review with the project owner. Verify both themes and directions across phone/tablet/desktop widths, denied reads, hidden mutations, filtering/paging, and empty/error/refresh behavior with the feature and engine suites.

| Capability | Costs Yes/No and reason | History Yes/No and reason |
|---|---|---|
| Header count | Yes · Server total | Yes · Server total |
| Statistics/KPIs | No · No trusted aggregate across currencies | No · Filtered count is sufficient |
| Search | Yes · Product and SKU through the current query | No · No server text search |
| Filters / clear chips | Yes · Currency ID and search with FilterBar | Yes · Target type and existing date range with FilterBar |
| Sort | Yes · Update date and both costs, with variant ID tie-break | No · Fixed newest-first with audit ID tie-break |
| Paging / page-size | Yes · Server paging with engine size selector | Yes · Server paging with engine size selector |
| Table | Yes · Compare costs | Yes · Compare historical values |
| Cards | Yes · Labeled fields at narrow widths | Yes · Audit values and reason at narrow widths |
| Grid | No · Financial comparison needs labeled fields | No · Audit records need labeled fields |
| View switching | No · One dataset | No · One dataset |
| Central field visibility | No · No applicable setting | No · No applicable setting |
| Mode persistence | Yes · Separate ViewModeCubit screen ID | Yes · Separate ViewModeCubit screen ID |
| Selection | No · No supported batch operation | No · Immutable audit |
| Bulk actions | No · Model edit is a distinct single operation | No · Immutable audit |
| Add / quick create | No · Variant costs originate from existing products | No · Entries originate from server cost adjustments |
| Edit | Yes · Existing adjustment editor for variant/model | No · Immutable audit |
| Duplicate | No · Financial record | No · Immutable audit |
| Delete | No · Server provides no cost delete flow | No · Immutable audit |
| Archive / activate / deactivate | No · No status field | No · No status field |
| Per-row actions | Yes · Scoped edit and model-edit through engine actions | No · No audit writes or linked route required |
| Export | No · No approved scoped export contract | No · No approved scoped export contract |
| Printing | No · No print workflow | No · No print workflow |
| Empty without filters | Yes · CrudDataSection empty copy | Yes · CrudDataSection empty copy |
| No results | Yes · CrudDataSection filter reset | Yes · CrudDataSection filter reset |
| Loading | Yes · Engine initial/refresh states plus lookup loading | Yes · Engine initial/refresh states |
| Error / retry / stale | Yes · Engine projection and currency lookup retry | Yes · Engine projection and retry |
| Refresh | Yes · Manual and following confirmed edits | Yes · Manual for newly recorded adjustments |
| Branch/role access | Yes · costs.view before mounting and costs.manage on mutations | Yes · costs.view before mounting, server RLS |
| Currency/units | Yes · Money and row currency rules | Yes · Input and base currency rules |
| Open detail | No · Table/cards and adjustment editor suffice | No · All relevant audit fields shown in table/cards |
| Detail identity / status | No · No detail route | No · No detail route |
| Detail sections / tabs | No · No detail route | No · No detail route |
| Related records / usage | No · Product context is already returned | No · Target names enriched by existing lookup |
| Breadcrumb / back | Yes · Costs breadcrumb and history action | Yes · Breadcrumb links back to costs |
| Confirmation + dirty | Yes · Existing shared dialog and adjustment preview flow | No · No mutation |
| Entity selection | Yes · Currency filter uses reusable picker source; no new selectable entity | Yes · Target-type picker filters audit; no new selectable entity |
| Responsive phone/tablet/desktop | Yes · Engine table and labeled cards | Yes · Engine table and labeled cards |
| RTL/LTR, language | Yes · AppKey and directional stock components | Yes · AppKey and directional stock components |
| Theme/density/accessibility | Yes · Theme tokens and accessible row actions | Yes · Theme tokens and readable audit values |
| Report period/totals/drill-down | No · Operational list | No · Dates constrain audit list without aggregation |
| Wizard progress/resume | No · Existing single adjustment dialog | No · Read-only list |
