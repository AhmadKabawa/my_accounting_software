# A6 — Finance balances (read-only)

Route `/finance/balances`; existing A6 specification and A-76 read contract. One paged read-only list, three in-place toolbar tabs (customers, suppliers, financial accounts); no alternate editor or write operations.

| Capability | Decision and reason | Core / contract |
|---|---|---|
| Identity / access | Party + currency, account + currency; branch projection includes branch; scope from get_my_access | AccessSnapshot, RLS |
| Data | Actual server debit/credit or in/out, net and last date; no computed money, no cross-currency totals, no invented zero | A-76, Money |
| Scope safety | Restrict balance requests to verified unrestricted superadmin snapshot; restricted users see explicit pending REST/JWT state, no balance request | A-76 acceptance, fail closed |
| Tabs | Customers, suppliers, accounts; switch in place, reset page, preserve compatible filters | AppTabs selector in toolbarViewSelector |
| Header / search / filter | Breadcrumb, name search, currency (including inactive), authorized branch or general, removable chips | CrudListScreen, CurrencyPickerField, CoreEntityPickerField |
| Sort / paging | Stable name/currency sort with ID tie-break, selectable 10/25/50/100 | CrudSortConfig, server pages |
| Branch role membership | Branch view lacks is_customer/is_supplier; branch projection filtered server-side then bounded role membership checks, exact page/count after intersection; no client scope repair | A-76 branch view + role tables |
| Views | Table and cards; financial accounts support cards, mobile cards; saved view preference retained | CrudDataSection |
| Stats | Record count only; no aggregate cards across currencies | Shared list count |
| Actions | No create/edit/delete/bulk/duplicate/export/print. Statement and payment actions deferred until real A7/FIN-01 routes and authorization exist | Read-only capabilities |
| States | Pending access, denied, unverified scope, loading, failure/retry, empty, missing value | FinanceStatusPage, CrudListScreen |
| Verification | Tests for scope and branch membership, exact amount and currencies, query, potential stale user; visual test via CI | No local Flutter/Dart, REST/JWT and visual manual pending |

Layout: desktop tabs/filter/search toolbar → table; narrow tab selector → cards. No additional headings for each tab. Existing documented design is the approved source; no new Core API or schema changes.
