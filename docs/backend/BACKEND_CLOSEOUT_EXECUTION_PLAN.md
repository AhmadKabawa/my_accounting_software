# Backend closeout execution plan

Target: test project `mgtkjmkaydqrugvhplci`. Merge verified stages into `integration/backend-closeout` only. Changes to `main` require new explicit owner authorization. Keep application code and production unchanged. Use separate commits and verify the exact tree with CI.

1. Archive and cost-view evidence: #385 and #386 passed CI and are integrated. #388 promotes that verified tree to main.
2. Security inventory #387 passed CI 52667476374 and was merged into integration at `5ac17936`. Verify unresolved consumers and actual role behavior separately. Repeat cost-view cases via real HTTP/JWT; the 16 passing SQL assertions used simulated claims. Record leaked-password protection and unresolved caller evidence separately.
3. Recover prior definitions and ACLs for rollback rehearsals. Keep rollbacks that require DROP blocked under the current constraint. Do not reapply installed migrations.
4. Rebase owner migration 91 on the live B75 definition. The superseding migration 118 passes the refreshed exact guard. Keep installation gated on role, replay and concurrency evidence. Follow with the owner posting guard, transfer reversal and idempotency, then drawer attribution.
5. Address remaining stock conflict, return recovery, storage and lookup contracts. Record SQL and PostgREST results separately. Keep year close, market cost, storage deletion and v2 boundaries as instructed.

## Follow-up evidence

- T-B2: [#395](https://github.com/AhmadKabawa/my_accounting_software/pull/395) merged into integration at `ed5f1484` after CI 52699643046. Drawer regression and repeated reversal passed. Separate draft cancellation, true concurrent reversal, and HTTP/JWT remain open.
- Owner role 118 [#393](https://github.com/AhmadKabawa/my_accounting_software/pull/393): baseline, replay, legacy smoke and exact rollback passed on test. CI 52699379029 passed. Keep staged until two-session concurrency and real HTTP/JWT are evidenced.
- Owner payment 119 [#394](https://github.com/AhmadKabawa/my_accounting_software/pull/394): scope, missing/inactive owner and grant denial tests passed in rollback-only SQL. CI 52699138253 passed. Active bank contribution and withdrawal, both replay denials, and reversal after deactivation now pass rollback-only SQL. CI 52703284900 covers the new evidence commit. The deactivation race and real JWT remain open.
- Stock-conflict 120 [#396](https://github.com/AhmadKabawa/my_accounting_software/pull/396): baseline P0001 and candidate ERP22 reproduced with the same details. Exact rollback rehearsed. Concurrency and HTTP/JWT remain open.
- B-39 [#397](https://github.com/AhmadKabawa/my_accounting_software/pull/397): merged into integration at `1432cce8` after CI 52702517541. Validator and attachment denial passed in a read-only SQL role probe. Authorized attachment and HTTP/JWT remain open. Deletion is held under the current constraint.
- B-47 V5: [staged evidence](https://github.com/AhmadKabawa/my_accounting_software/tree/25b856b400d1e48a487658e7ea92a1177fbe015f) covers the deployed one-primary barcode constraint, single-statement rollback and permission denial with simulated claims. The remaining B-47 cases and real JWT are open.
- T-B3 [candidate 121](https://github.com/AhmadKabawa/my_accounting_software/tree/cd605d8bb860c3d536c935ad86b4c919f508c0fe): reproduced the false zero and proved the omitted balance, continued account discovery, same-branch actual balance, out-of-branch denial and exact rollback in SQL. Independent-connection contention, actual REST/JWT and picker rendering remain open.
- B-71 [payment evidence](https://github.com/AhmadKabawa/my_accounting_software/tree/be35103a58635b8fb5b8a3e9b15bd42b888c0830): the public posting path and ERP03 rejection of a posted line edit passed in rollback-only SQL. Seven posting paths and actual HTTP/JWT remain open.
- N-05: existing return RLS scopes by branch and does not enforce draft creator. Define a creator-and-branch scoped recovery contract before wiring Flutter. Verify timeout replay and independent-session behavior before deployment.

All four candidates are pending SQL files. Test-project ledger installation is intentionally outstanding. No promotion to main in this cycle.
