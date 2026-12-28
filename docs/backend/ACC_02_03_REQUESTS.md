# ACC-02 / ACC-03 — pending backend requests

**Status:** source implementation only; REST/JWT/RLS and SQL integration not verified; no database changes applied.

| Gap | Conservative UI / pending contract |
|---|---|
| Year closing | No UI. SQL 62 proposes an authenticated global operation, stable annual net revenue/expense balances, locked year with no drafts and an exact, existing OPEN period covering Jan 1 following year. Posting back into a locked period would violate the current journal guard. Owner must approve opening-date treatment and verify the effect on reports. |
| Global period closure | A branch-restricted client's DRAFT count may omit other branches. Closing is disabled unless super-admin scope and exact DRAFT count can be established. Request atomic global close RPC with both accounting.manage AND accounting.post and authoritative draft count; ensure no concurrent draft creation between warning and update. |
| Fiscal period state | PATCH uses expected current state and representation. Empty response is conflict; refresh. Server RLS alone grants accounting.manage; request server enforce both manage and post for transitions and audit close/reopen actor and time. |
| Journal reversal | Require POSTED, no reversal_of_id, no source_id, post permission and branch operation scope. If uncertain RPC result (including timeout), re-read, do not resend during the same detail session. Request idempotent reversal outcome and atomic source/status/actor validation; existing partial unique reversal index is necessary but not proof of RPC authorization. |
| Names and visibility | RLS may hide joined account, branch, user, party, period or currency. Show unavailable, never raw identifiers or synthetic zero. Request scoped display projections. A journal with invisible related rows may not have a source/reversal link until permission is granted. |
| Source documents | Only known implemented routes with destination permission and selected branch are linked. Warehouse scope is not included in journal rows; stock adjustment link restricted to global admin conservatively. Request permission-safe source metadata (including warehouse and source context). |
| Consistent totals | Exact counts and all line pages are read with stable id ordering; no aggregate RPC or snapshot token exists. Request atomic journal detail projection and authoritative totals (including base currency). |
| Unknown/unimplemented source paths | PURCHASE_RETURN, TRANSFER_SHIP, TRANSFER_RECEIVE, MONEY_TRANSFER, CASH_RECON and opening/closing entries show source text, not a guessed route. |
| Year close zero result | If every revenue/expense net is zero, SQL refuses to fabricate zero lines. Request approval of a no-op closure marker, if needed. |

## SQL review
- `pending_migrations/62_year_closing.sql`, `62_year_closing_rollback.sql`, `62_year_closing_tests.sql` are **NOT APPLIED**. No application RPC is wired to them.
- Verify helper signatures, source-type contract, idempotency, rollback prevention, date policy, privileges, branch scope and financial report treatment on disposable database.
- Validate real JWT/RLS and all fixture cases, duplicate/concurrent attempts and atomic rollback before deployment.
