# Suppliers list — batch 3

Route `/parties/suppliers`, CRUD list (`PartyKind.supplier`). Role ID is row/deep link; `party_id` is linked identity. Existing name, company, phone, supplier code, status and readable balance context retained. Do not infer signed balances (B-75).

| Capability | Decision and reason | Core / contract |
|---|---|---|
| Header/search/count | Yes; server company/phone/name/code, exact count | CrudListScreen, PartyQuery |
| Stats | Total/active/inactive in current search and balance direction scope; exact count when available | Server totals normally; full scoped page scan for direction |
| Filters | Active/inactive/all + owes us/we owe/all; combine, remove chips, reset page | CoreEntityPickerField fixed enums in shared filter toolbar |
| Sort/paging | Name/code with stable ID tie-break, selectable page size | CrudSortConfig/onPageSizeChanged |
| Views | Table/cards and stored mode; no grid | CrudDataSection |
| Add/details | Same standard EntityEditor dialog for add/edit via flows; details by role ID; legacy new route opens same dialog | CrudFlowsConfig, CrudDataSection |
| Access | parties.view with existing parties.manage or purchasing.create conversion path; no expansion | PartyAccess, route, Cubit, RLS |
| Duplicate/delete/bulk/export/print | Bulk activate/deactivate only via shared selection; no duplicate/delete/export/print contract | CrudBulkConfig, CrudStatusColumnConfig |
| States | Shared loading/error/retry/empty, read-only and balance failure | CrudListScreen |

Balance direction uses A-76 signed balance from the existing readable server view, independently per currency: positive = owes us; negative = we owe; a mixed-currency party can match both; missing rows are unknown. No fake live financial records, numbers remain hidden until REST/JWT scope verification. Filter scans all matching role pages before slicing, not just the visible page; a dedicated server join/RPC is a future scalability improvement. Routes use role-specific page/provider keys; test switching customer/supplier with identical IDs. No DB changes.
