# Migration 75 — test database verification

**Applied**, 2026-12-28, only to approved test project `test vaude store with claude` (`mgtkjmkaydqrugvhplci`). Migration ledger version `20261228133147` / `75_pos_shift_history`; exact registered statement equals repository SQL including transaction delimiters. 72 and 74 were already registered; no conflicting 75 functions existed.

## Execution evidence

- Rehearsal: exact migration DDL and acceptance suite in a single explicit transaction; rollback succeeded. First harness attempt omitted migration SQL due to comment prefix; it failed missing RPC before data committed; corrected rehearsal passed.
- Applied exact 75 using the Supabase migration connector after owner approval. Reran **identical** acceptance suite on the registered functions and received `75 acceptance passed; synthetic fixtures rolled back`.
- Rollback script: rehearsed all five drops inside transaction then rolled back; post-rollback function existence restored. No durable rollback.
- Ledger registry verified byte-for-byte, four public functions are executable by authenticated only (not anon); private erp.pos_history_rows not executable by either; functions have empty search_path. Advisor reported intentional authenticated SECURITY DEFINER RPC warnings; role and branch gate, owner-only cashier scope, explicit status gate and restrictive grants tested. See [Supabase advisory remediation](https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable).
- Residual fixture check: zero generated test users, parties, cashboxes, terminals and expenses. No production writes.

## Acceptance matrix

| Check | Result |
|---|---|
| Two branches, synthetic terminals/cashboxes, two native currencies, actual CASHIER/MANAGER/ACCOUNTANT role assignments | Pass |
| Authenticated opening own/coworker/foreign shift, exact history filters, selector scope, stable pagination, invalid sort/type | Pass |
| Own open shift metadata only, blind-count X and open Z denied; foreign cashier same branch and other branch denied | Pass |
| Manager/accountant authorized branch metadata, manager X projection for other cashier; foreign-branch X denied | Pass |
| Actual expense 10 posted via 74, posted sale paid through existing payment core, half cash returned via existing return RPC, movements correctly linked to shift | Pass |
| X: distinct native currency rows, expected equals authoritative ledger, exact decimal strings | Pass |
| Close with server cash count; Z includes opening, receipts, cash refunds, expense and stored reconciliations, linked return and expense, correct amounts and identity; closed X denied | Pass |
| Manager closed detail authorized; unrelated cashier denied | Pass |

Acceptance uses actual PostgreSQL authenticated role and mock JWT claims; fixture sale was an ordinary posted sale funded in the shift, not a physical POS checkout, so Z sale-document link/invoice count of actual POS checkout still needs acceptance. No HTTP login or physical printer tested. No client-side Flutter execution claimed. Original parameterized fixture test is retained; self-contained acceptance is the executed file.

[Executed SQL](../tests/75_pos_shift_history_acceptance.sql) · [Migration](../migrations/75_pos_shift_history.sql) · [Rollback](../rollbacks/75_pos_shift_history_rollback.sql).
