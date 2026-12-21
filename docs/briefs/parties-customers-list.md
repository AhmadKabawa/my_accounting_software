# Customers list — batch 3

Route `/parties/customers`, CRUD list (`PartyKind.customer`). Role ID is the row/deep-link identity; `party_id` is the linked party identity. Preserve name, company/person information, phone, customer code, role status, credit limit/currency (manage-only), and readable balance context; never infer a signed balance (B-75).

| Capability | Decision and reason | Core / contract |
|---|---|---|
| Header/search/count | Yes, existing phone/name/code server search and exact count | CrudListScreen, PartyQuery |
| Stats | Total/active/inactive in current search and balance direction scope; exact count when available | Server totals normally; full scoped page scan for direction |
| Filters | Active/inactive/all + owes us/we owe/all; combine, remove chips, reset page | CoreEntityPickerField fixed enums in shared filter toolbar |
| Sort/pagination | Name/code stable ID tie-break, table sort and selectable page size reset page 1 | CrudSortConfig/onPageSizeChanged |
| Views | Table/cards, retained saved mode, no grid | CrudDataSection |
| Add/details | Same standard EntityEditor dialog for add/edit via flows; details by role ID; legacy new route opens same dialog | CrudFlowsConfig, CrudDataSection |
| Access | Existing parties.view and parties.manage rules; no grants added | PartyAccess, route guard, Cubit, RLS |
| Duplicate/delete/bulk/export/print | Bulk activate/deactivate only via shared selection; no duplicate/delete/export/print contract | CrudBulkConfig, CrudStatusColumnConfig |
| States | Shared loading/error/retry/empty, read-only view, balance failure warning | CrudListScreen |

Balance direction uses A-76 signed balance from the existing readable server view, independently per currency: positive = owes us; negative = we owe; a mixed-currency party can match both; missing rows are unknown. No fake live financial records, numbers remain hidden until REST/JWT scope verification. Filter scans all matching role pages before slicing, not just the visible page; a dedicated server join/RPC is a future scalability improvement. Routes use role-specific page/provider keys; test switching customer/supplier with identical IDs. No DB changes.
