# Suppliers list — batch 3

Route `/parties/suppliers`, CRUD list (`PartyKind.supplier`). Role ID is row/deep link; `party_id` is linked identity. Existing name, company, phone, supplier code, status and readable balance context retained. Do not infer signed balances (B-75).

| Capability | Decision and reason | Core / contract |
|---|---|---|
| Header/search/count | Yes; server company/phone/name/code, exact count | CrudListScreen, PartyQuery |
| Stats | Total/active/inactive via server totals in current search/party scope | ListStatsBar; page size 1, missing count blank |
| Filters | Status cards + exact linked party picker to disambiguate records; removable chips | PartyLookupCubit owner source, CoreEntityPickerField.fromSource, filterControls |
| Sort/paging | Name/code with stable ID tie-break, selectable page size | CrudSortConfig/onPageSizeChanged |
| Views | Table/cards and stored mode; no grid | CrudDataSection |
| Add/details | Standard add opens existing create route; details edit/status, notes | onAdd / extraRowActions |
| Access | parties.view with existing parties.manage or purchasing.create conversion path; no expansion | PartyAccess, route, Cubit, RLS |
| Duplicate/delete/bulk/export/print | No, unique/shared identity, referenced invoices; unsupported operations | explicit capabilities |
| States | Shared loading/error/retry/empty, read-only and balance failure | CrudListScreen |

Currency default is a role property, not transaction currency; defer additional filter until owner source permission and historical selection contract is verified. Exact party selector uses existing role-scoped party lookup, not a local replacement, no quick create. Test narrow/wide, RTL/LTR, read-only, purchase conversion path, counts, filters, page size and direct navigation. No DB changes.
