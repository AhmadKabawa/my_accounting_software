# Integration impact — payment vouchers
1. Parties (supplier/customer), financial accounts, reasons, branches, currencies, rates, invoices/returns and balances.
2. Select active records; complex create via A route with return only when available.
3. Party/account/statement links pending A route; invoice/return links via purchasing route only.
4. AllocationTable, BalanceStrip, StatusStepper, Money/Rounding, paged list, get_my_access.
5. finance.payments and can operate branch; payment.cancel for reverse; RLS final authority.
6. Direction, reason applies_to/type, active account currency, positive amounts, complete allocation, no excess settlement, same-currency advance; N-14.
7. Server filter/date/order/page; exclude employee/owner types at source; due-date allocation, not only current list page.
8. Draft CRUD; post/reverse RPC; preserve returned reversal linkage; no direct balance writes. Refund only as declared by backend.
9. B-70 open; B-71 applied/SQL simulated, DRAFT default and ERP02 direct transition, REST/JWT pending; N-04 no number, N-06 View does not subtract returns; no schema changes or direct advance applications.
10. Fake data/Cubit/rounding/reversal/Widget matrix; owner live JWT, ERP16, period and journal acceptance NOT_VERIFIED.
