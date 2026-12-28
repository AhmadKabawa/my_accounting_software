# POS drawer movements

Migration `72_pos_drawer_financial_movements` was registered in the connected Supabase test project as `20261228002912`. The workspace migration is a copy of the registered SQL with the explicit transaction wrapper used for manual execution.

| File | Purpose |
|---|---|
| [Migration](migrations/72_pos_drawer_financial_movements.sql) | Attribute eligible ledger entries during posting and require a fresh blind count after drawer activity changes. |
| [Rollback](rollbacks/72_pos_drawer_financial_movements_rollback.sql) | Restore the prior routine definitions and remove the private count snapshot. The ledger remains append-only. |
| [Reproduction](tests/72_pos_drawer_financial_movements_repro.sql) | Pre-migration evidence. Opening cash 100 plus a posted payout of 10 still produced an expected amount of 100. |
| [Regression](tests/72_pos_drawer_financial_movements_tests.sql) | After applying the migration, use a single transaction ending in rollback on the approved test project. |
| [Historical review](reports/72_pos_drawer_unlinked_movements_report.sql) | Read-only query of unlinked cash movements on configured POS cashboxes. |

The regression passed before deployment in a rollback transaction and again against the registered migration. It covers shared drawers, expense and journal reversal, S65 review, receipt and payment vouchers, payroll payments and advances, bank transfers, and stale counts with changed and restored net cash. Another rollback transaction verified that the rollback restores the original definitions of all four modified routines.

Existing open-shift count attempts created before this migration require a fresh count. Cash movement counts are private to the server. An unlinked historic entry is a review candidate because current terminal configuration alone cannot establish historic shift ownership.

## POS shift expenses — migration 74

**Applied only to the owner's approved Supabase test project**, version `20261228131546`. The registered migration statement matched the source byte-for-byte (including BEGIN/COMMIT). Do not reapply it on this project. Production untouched.

| File | Purpose |
|---|---|
| [Migration](migrations/74_pos_shift_expenses.sql) | Own-open-shift context, atomic post and scoped expense list. |
| [Rollback](rollbacks/74_pos_shift_expenses_rollback.sql) | Drop the four newly installed functions; rollback rehearsal restored them. |
| [Original parameterized tests](tests/74_pos_shift_expenses_tests.sql) | Historical contract and added owner/closed-shift cases. |
| [Executed acceptance](tests/74_pos_shift_expenses_acceptance.sql) | Real database, synthetic rollback-only drawer and actors using existing CASHIER/ACCOUNTANT roles. |

Acceptance passed before installation (migration + test in one rolled-back transaction) and again after registered installation. Authenticated SQL role exercised actual expense INSERT/RETURNING, posting, journal, attribution, retry and list; this is **not external JWT/HTTP or Flutter UI acceptance**. See [verification](reports/74_pos_shift_expenses_verification.md).

## POS shift history — migration 75

Applied to approved test project only, version `20261228133147`, exact registered SQL verified. Do not reapply. [Migration](migrations/75_pos_shift_history.sql), [rollback](rollbacks/75_pos_shift_history_rollback.sql), [original tests](tests/75_pos_shift_history_tests.sql), [executed acceptance](tests/75_pos_shift_history_acceptance.sql), [verification](reports/75_pos_shift_history_verification.md). Actual authenticated SQL-role acceptance passed before and after deployment; no durable fixtures. X/Z and branch permissions verified at database projection level, not physical printing.
