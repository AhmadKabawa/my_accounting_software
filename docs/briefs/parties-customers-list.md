# Customers list — batch 3

Route `/parties/customers`, CRUD list (`PartyKind.customer`). Role ID is the row/deep-link identity; `party_id` is the linked party identity. Preserve name, company/person information, phone, customer code, role status, credit limit/currency (manage-only), and readable balance context; never infer a signed balance (B-75).

| Capability | Decision and reason | Core / contract |
|---|---|---|
| Header/search/count | Yes, existing phone/name/code server search and exact count | CrudListScreen, PartyQuery |
| Stats | Total/active/inactive, server exact count per role and current search/party scope | ListStatsBar; roles query page size 1; unavailable count is blank |
| Filters | Status cards + exact linked party picker (distinguishes shared/similar names); removable values | filterControls, activeFilters, owner PartyLookupCubit via CoreEntityPickerField.fromSource |
| Sort/pagination | Name/code stable ID tie-break, table sort and selectable page size reset page 1 | CrudSortConfig/onPageSizeChanged |
| Views | Table/cards, retained saved mode, no grid | CrudDataSection |
| Add/details | Same standard EntityEditor dialog for add/edit via flows; details by role ID; legacy new route opens same dialog | CrudFlowsConfig, CrudDataSection |
| Access | Existing parties.view and parties.manage rules; no grants added | PartyAccess, route guard, Cubit, RLS |
| Duplicate/delete/bulk/export/print | Bulk activate/deactivate only via shared selection; no duplicate/delete/export/print contract | CrudBulkConfig, CrudStatusColumnConfig |
| States | Shared loading/error/retry/empty, read-only view, balance failure warning | CrudListScreen |

No new financial aggregate, branch or price-list filter; no owner-scoped historical price-list source contract is established. Picker selects linked parties from the current role kind using the existing owner source, no quick create; selecting does not alter identity. Inactive roles and historical linked parties remain selectable when read-permitted. Test RTL/LTR, narrow/wide, read-only, exact counts, selection, clear, page size and direct details navigation. No schema/RLS change.
