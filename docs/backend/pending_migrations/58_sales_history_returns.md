# 58 · Sales history and returns

Pending owner approval. Do not install on the linked project until approved.
Main at review was `562e407`. The test project's live sale, return, payment and
shift functions were inspected read-only. Live expected cash does not have the
v57 counter. Install the approved v57 package first on a disposable database to
verify the complete cash closing path. History details and reprints honor the
v57 blind count on raw shift payment data. The authorized return context still
provides the invoice-currency refund ceiling required to decide a return.

## Tests

Run `58_sales_history_returns_tests.sql` as a migration-verification role in
psql with `ON_ERROR_STOP=1`, using explicit disposable fixtures. The script
rolls back its changes and never selects a production fixture on its own.

| Setting (`sales.test.*`) | Fixture |
|---|---|
| `actor` | Cashier with `sales.view`, `sales.return`, operation grants on the fixture branches/warehouses and no `finance.payments` |
| `no_shift_actor` | Another cashier with return/branch/warehouse grants but no open shift |
| `forbidden_actor` | User with `sales.return`, denied operation on the cash invoice's branch |
| `session` | Actor's open uncounted shift at the cash invoice branch with a cash account in the original invoice currency |
| `cash_sale` | One posted line, at least two units, fully paid, no existing returns, active damaged warehouse, and amounts that use exact legacy rounding |
| `credit_sale` | One posted line, named customer, original total greater than allocated receipts, no prior returns |
| `anonymous_sale` | Posted cash invoice, walk-in customer, one sale item |
| `no_damage_sale` | Posted named-customer invoice, one line, accessible branch and no active damaged warehouse |

Use `select set_config('sales.test.actor', '<uuid>', false)` and the same pattern for
the remaining values before running the rollback script. The suite checks
S19-AC1/2/3 and S80-AC1, including the actual v57 expected-cash function.

Two connections, same disposable cash sale, different request UUIDs, both
transactions end with rollback. In A, begin and call the RPC with the final
remaining quantity without closing the transaction. In B, begin, set an
explicit short `lock_timeout`, and call the RPC for the same final quantity.
B must wait on A and fail with `55P03`; roll back B, then A. Repeat with
the same UUID to verify the replay waits for the invoice lock as well. The
single-connection suite verifies replay and over-quantity after a successful
post in the test transaction.

## Accounting review

Exact undiscounted tax and exact currency rounding reuse the existing posting.
Header-discounted taxable invoices, accumulated rounding, and any line whose
return valuation cannot be represented exactly remain blocked pending the
owner decisions in the [specification](../../design/specs/SALES_HISTORY_RETURNS.md).
The cash helper is private. It posts the existing cash and receivables movement
for a same-currency payment, documents the `CUSTOMER_REFUND` line and allocation,
and ties it to the caller's locked open shift.

## Rollback

Take the ordinary test-database snapshot before staging the migration. Verify
there is no deployment still calling these endpoints before applying the
rollback SQL. It restores the prior item trigger body, removes the new status
guard and endpoints, and drops the private retry table. If requests have
been posted, preserve a database backup including the retry table before
rolling back. Posted business documents, movements and journals remain in place.
