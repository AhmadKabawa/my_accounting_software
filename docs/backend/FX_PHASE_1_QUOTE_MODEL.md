# FX Phase 1 — Three-sided USD quote model

## Contract

- Entry is fixed to 1 USD = X foreign currency. USD is the base currency.
- Each approved rate stores buy_quote, book_quote and sell_quote. The legacy
  rate column mirrors book_quote. Enforce buy_quote <= book_quote <= sell_quote.
- Existing exchange-rate rows were backfilled with buy_quote = book_quote =
  sell_quote = rate. The existing immutability guard was disabled only during
  this backfill and restored in the same migration.
- Quote resolution uses only approved canonical USD -> foreign rows that were
  available at the requested timestamp, ordered by rate_date DESC, id DESC.
  Inverse-direction rows remain history and are not selected.
- fx_side(operation) reads FX_SIDE_<OPERATION> from GLOBAL only, then applies
  the agreed default map when no valid global override exists.
- Cross rates are read-only: buy(A->B)=buy_B/sell_A,
  sell(A->B)=sell_B/buy_A, and book(A->B)=book_B/book_A.

## Document snapshots

The migration adds fx_quote, fx_side, fx_rate_id and fx_at to sales,
purchase_invoices, expenses, payment_lines, sales_returns and purchase_returns.
New draft documents capture their selected quote and source identity. The
legacy exchange_rate columns keep their old reciprocal meaning. Existing
documents remain null and are not backfilled.

Purchase invoice FX-71 selections are stored in `purchase_invoices.fx_selection`
(`side`, `quote`, `rate_id`) while `exchange_rate` retains its reciprocal meaning.
The selected quote is snapshotted in `fx_quote`, `fx_side`, `fx_rate_id` and
`fx_at`; posting consumes that saved quote. A manual selection records the actor
and approved reference when present. Its reason is optional. Reversals and
returns copy the original snapshot; where the source predates this model, the
new reversal derives a BOOK snapshot from the original exchange_rate without
changing the original document.

General cash expenses use BOOK_VALUATION=BOOK. Payroll-specific expenses use
EXPENSE_SALARY=SELL in Phase 5.

## Files and migrations

The [December 25 archive](applied_migrations/2026-12-25/README.md) and [December 26 FX-71 archive](applied_migrations/2026-12-26/README.md) record the SQL files, tests and database versions.

| File | Ledger name | Purpose |
|---|---|---|
| 60_fx_quote_sides.sql | fx_quote_sides | Quote columns, helpers, document snapshots and RPC compatibility |
| 60_fx_quote_sides_rollback.sql | — | Guarded rollback; refuses to discard distinct quotes or saved snapshots |
| 60_fx_quote_sides_tests.sql | — | Transactional quote, cross-rate, side policy and snapshot tests |
| 61_fx_canonical_rate_views.sql | fx_canonical_rate_views | Canonical USD history and latest approved views |
| 61_fx_canonical_rate_views_rollback.sql | — | Restore prior latest view and remove canonical history view |
| 61_fx_canonical_rate_views_tests.sql | — | Ensure inverse rows are excluded from operational views |

Both migrations were first executed together with their acceptance scripts in
a transaction ending in ROLLBACK, then applied from the saved Git files to the
designated test project. The acceptance scripts were rerun after application
and passed. The ledger versions are 20261225052536 and 20261225053109.

## Known follow-up

The new snapshot fields and quote RPC are in place. The next phase must migrate
money inputs and posting paths to consume fx_quote directly so base amounts
are calculated as amount / book_quote, never from a rounded reciprocal.
The Flutter analyzer and full test suite are scheduled at the phase 1+2
checkpoint; local Flutter/Dart executables are unavailable in this workspace.


## FX-71 — Operation selection and manual audit

- `purchase_invoices.fx_selection jsonb` stores the draft selection. Supported sides are `BUY`, `BOOK`, `SELL` and `MANUAL`; approved numeric matches are canonicalized to the approved side.
- `cost_adjustments.fx_manual_by uuid` records the actor and `fx_reference_quote numeric` records the approved reference quote when one exists. `fx_book_quote` remains the book comparison value.
- A distinct manual quote requires `fx.rate.manual` and must satisfy the configured inclusive deviation bounds. The FX override reason is optional; the cost adjustment's business reason remains required.
- This supersedes the earlier Phase 0 decision that required a reason for a manual purchase-invoice override.
- Migration `fx_rate_field` was recorded as `20261226000932`. The migration file matches the recorded `schema_migrations.statements` exactly. Its rollback-only SQL acceptance test ran after application and returned without SQL error; this does not establish REST/PostgREST or HTTP JWT verification.
