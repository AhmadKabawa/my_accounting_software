# Migration 74: POS shift-expense acceptance — 2026-12-28

Owner explicitly approved migration 74 and test execution; only connected active test project (test vaude store with claude) used. No production, main merge, migration 75, real-user changes, or durable test records. Base source: feat/c1-pos-documents@18853200, SQL blob `f52ecfe5ff9a561f65bd9a9787a08626b6f60f15`.

| Evidence | Actual outcome |
|---|---|
| Dependencies | 72 registered at 20261228002912; POS ledger and posting RPC signatures present; open accounting period; CASHIER has pos.session, finance.expenses, reconcile.cash. |
| Before apply | Exact 74 SQL and synthetic acceptance in one transaction ending ROLLBACK; passed. Verified four RPCs absent afterward and fixture refs absent. |
| Apply | Supabase apply_migration successful; version `20261228131546`, name 74_pos_shift_expenses. Recorded statements[0] exactly equals archived SQL. |
| After apply | Re-ran [acceptance SQL](../tests/74_pos_shift_expenses_acceptance.sql) on registered migration; result: "74 cashier regression passed; synthetic fixtures rolled back". |
| Rollback rehearsal | Executed the four DROP statements in a transaction, asserted RPC absent, ROLLBACK, confirmed RPC restored. No rollback of registered migration. |
| Grants | Three public functions EXECUTE authenticated, not anon; helper erp.pos_own_expense_shift neither; all SECURITY DEFINER with empty search_path, explicit ownership/permissions/branch checks. |
| Security advisor | Standard authenticated SECURITY DEFINER executable warning; intentionally constrained RPCs, no broad grant correction made. [Lint 0029](https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable). |
| Cleanup verification | 0 T74 synthetic terminals/cashboxes/expense references and 0 generated drawer test Auth identities after test; no original shift or drawer used for posting. |

## Tested behavior

- Synthetic two-currency cash drawer and two cashiers: choose base currency when multiple accounts; no expected/balance in context.
- Authenticated actual CASHIER role creates draft and receives ID under RLS, posts with correct shift, one outgoing movement 10, opening 100 -> expected 90 only on owner shift; coworker remains 100.
- Exact two-line journal (expense debit 10 and cash credit 10); duplicate post returns same session, no second movement.
- Coworker/foreign draft and wrong financial account rejected without posting; accountant can review S65 but cannot enter cashier posting context; CASHIER cannot see privileged review.
- Search, exact count, pagination, decimal text, invalid sort; no drawer balance in list.
- Closing counted shift forbids new expense, context returns only SHIFT_CHANGED; existing posted expense retry still succeeds.
- SQL fixture used two synthetic CASHIERs and one ACCOUNTANT (existing role permissions), isolated new cashboxes/accounts/terminal copied from reference settings; all transaction data rolled back. PostgreSQL sequence/identity counters may advance; no persistent business rows.

## Remaining / not equivalent to full end-to-end acceptance

- External PostgREST HTTP with real login JWT, browser UI and receipt attachment upload/storage were **not tested**. SQL role + simulated JWT claims checks the database contract under authenticated RLS, not HTTP/auth transport.
- Flutter tests under exact branch CI pending; manual Arabic/English titles, scan-focus restoration, receipt attachment failure and physical receipt are pending.
- App-level identity changes and uncertain draft INSERT response require coordination with repair 4A/5A. The old branch retains prior frontend architecture; repair 0A is now main history. No main merge performed.
- 75 remains pending; no additional migration or production execution authorized.
