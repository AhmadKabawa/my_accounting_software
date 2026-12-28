## Durable test installation — 2026-12-28

Owner explicitly authorized installation on test only. Supabase applied migration `80_pos_collection`, version `20261228134558`; acceptance suite rerun unchanged except result label: `80 collection acceptance passed; installed migration verified`. Residual request count 0, anon cancel execute false, authenticated cancel true, authenticated SELECT on private table false. 75 prerequisite confirmed, no 80 collision at installation. No production, no main merge. Concurrency across independent connections, REST/UI/physical printer and full shared finance regression remain release gates. Do not reapply. Historical rehearsal text below predates approval.

# Migration 80 — C2 debt collection rehearsal (2026-12-28)

**Pending, not installed.** Test project `mgtkjmkaydqrugvhplci`, 75 installed; production untouched. Exact SQL + acceptance fixture executed together inside BEGIN/ROLLBACK. Result: `80 collection acceptance passed; pending migration not installed`. Independent rollback rehearsal compared hashes of original post_payment_core/reverse_payment definitions; no C2 table or public post RPC after rollback.

Verified with synthetic authenticated cashier/manager/accountant actors, two branches, two native currencies and actual posted sales/returns/payments:
- Search, branch/actor/session ownership, permission, assigned tender, active shift, no cross-branch customer leak. Anon denied; private request table/helper denied.
- Net debt from canonical doc_due_paid: 100 base sale less 20 paid and 50 credit return => 30; second sale 40; separate native foreign due 2000.
- Base receipt 35 allocated 30 + 5 oldest first, foreign receipt 1000, residual native amounts 35 and 1000. Overpay/wrong currency/foreign drawer denied. Same UUID replays same result, mismatched payload denied, isolation from other cashier, no repost after closing/reversal.
- Actual payment/journal, exact movement/shift/currency, balanced journal; actual count/close and X/Z contract (Z includes both receipts). No permanent fixture or migration.

Limitations: one transaction sequential test, not a simultaneous multi-connection load/deadlock test. Common ordered sale lock affects finance post/reverse paths; repeat shared finance regression suite and concurrent collection vs normal payment/return/reversal/close before production. Open POS invoice excluded by design pending owner review. No REST/mobile/physical printer proof. Durable migration must be approved separately; verify anchor drift, migration sequence and rollback guard. Don't run rollback if collections exist. No merge to main.

Run from test-only DB already including 75: embed migration body without its transaction wrapper immediately after BEGIN of `../tests/80_pos_collection_tests.sql`; final ROLLBACK is mandatory. Do not execute migration alone unless explicitly approved. After approved installation, use tests as-is, always rollback fixtures.

Additional cancellation/replay rehearsal: PASSED. The shared request advisory lock serializes cancellation against pending posts; an immutable CANCELLED row prevents a delayed send from posting after cancellation. Cancel on already posted returns receipt, no payment reversal. Status alone does not permit deleting pending requests. Tested after closed shift, including retry and changed payload. Every request row (including cancellation) blocks rollback, preserving safety.
