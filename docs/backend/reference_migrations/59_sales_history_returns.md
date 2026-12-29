# 59 · Sales history and returns

The owner approved deployment to the active test project. The project already
had `57_pos_cashier` and `58_pos_final_cashier` registered. Sales history and
returns use migration 59 to keep the deployed sequence unique. History and
reprints honor the v57 blind count on raw shift payment data. The authorized
return context still exposes the invoice-currency refund ceiling.

## Tests

Run `59_sales_history_returns_tests.sql` as a migration-verification role in
psql with `ON_ERROR_STOP=1`, using explicit disposable fixtures. The script
rolls back its changes and never selects a production fixture on its own.
On the test project, prepend `59_sales_history_returns_test_fixtures.sql`
inside the same transaction, after setting `sales.test.terminal` to an active
test terminal ID. It creates fresh actors, two permissions groups, stock,
invoices, a payment and a shift for the test. The tests close that shift
using the registered count RPC and roll everything back.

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

The owner approved reversing original line tax by the quantity returned and
cumulative currency rounding. Each return settles the rounded cumulative
entitlement less the amount already posted. The final quantities settle
against the original saved invoice total. The per-line tax amount is stored
at posting. Legacy lines retain their historical journal valuation as the
starting point for future returns. If a legacy invoice has already paid out
more than its original total, it requires separate correction.

A zero-value cash selection can move stock and reverse applicable cost or tax.
It still requires the caller's own open shift and does not create a zero-value
payment. Positive refunds use the private cash helper and a same-currency
`CUSTOMER_REFUND` line and allocation, within the paid ceiling.

## Test-project record

Supabase migration history records `57_pos_cashier` at `20261227171041`,
`58_pos_final_cashier` at `20261227171744` and this migration at
`20261227220214`. The test-project rollback runs passed the v57 contract
and tender-planner checks, the v59 integration suite through shift close,
and two concurrent return attempts on the same invoice. The second call
waited on the invoice row. Fixture records did not persist.

## Rollback

Take the ordinary test-database snapshot before staging the migration. Verify
there is no deployment still calling these endpoints before applying the
rollback SQL. It restores the prior posting routine and item trigger body, removes the new
status guard and endpoints, and drops the private retry table and the per-line
tax evidence column. The original constraint applies to new writes, including
if a zero-cash return was posted before rollback. If requests have
been posted, preserve a database backup including the retry table before
rolling back. Posted business documents, movements and journals remain in place.
