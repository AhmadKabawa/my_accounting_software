# Monthly payroll list and employee detail

The existing /finance/payroll route displays one operating branch and selectable month. The employee query parameter opens details for the authorized employee in that same month. Use CrudListScreen and DetailPageTemplate with the existing salary terms, accrual, paid, remaining, open advances and status. Search and sorting use employee name, ID, due date and accrual status. Monetary readings keep currencies separate.

The new month read returns authoritative employee and currency totals. The legacy read provides a complete scoped month, so searching and sorting still precede local paging. No cash paid value or server summary is inferred from remaining balances. Apply-advance amounts can differ by currency from the accrual.

Setting terms, paying, issuing an advance and applying an advance use EntityEditor transaction dialogs. Existing accrual posting confirmation stays available. Require scoped finance/accounting access and the existing permission for each write. Payments and advance application keep the same UUID across retries of the same submitted values. An account and amount are suggested only when the currency is known. HR and party administration both remain required for the employee link.

The engine owns loading, empty and retry. The detail also treats a missing employee in the authorized month as empty. No screen exception applies.
