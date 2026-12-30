# Owner role 118 — test candidate

This rebases pending proposal [91](91_owner_party_role.sql) on the currently deployed B75 routine in `mgtkjmkaydqrugvhplci`. The old guard differed from the deployed source. The executable lines matched after comparing without comments and normalizing line endings. The [new guard](118_owner_party_role_rebased.sql) checks the full actual function body, invoker mode, empty search path and client grants. The [rollback](118_owner_party_role_rebased_rollback.sql) restores the captured definition and comment and uses the matching post-change guard. Both preserve existing grants.

## Observed on 2026-12-30

- The test migration ledger had no 118 or installed owner migration under the proposed 91–93 names.
- Ran candidate body, [SQL role scenarios](118_owner_party_role_rebased_tests.sql), and guarded rollback inside one transaction, removing only the files' outer transaction delimiters. Final ROLLBACK returned the success sentinel. The candidate was never registered. Fixture rows were rolled back. Identity sequences may advance.
- An authenticated synthetic owner reader created an owner on a visible existing party with a null share. Replay of the same create was rejected with `ERP22` / `role_exists`; a stale edit was rejected with `ERP33`; an exact-revision edit accepted 12.3456 and left a single owner row.
- Users without `owner.transactions` or without the required party-write grant were denied as appropriate. Invalid owner share did not leave a party row. A user with both write grants created a party and a 100% owner together.
- PostgreSQL-role assertions used simulated JWT claims. The [legacy smoke](118_owner_party_role_rebased_legacy_smoke.sql) passed in separate rollback-only transactions before and after the candidate: customer with its default address and supplier creation both succeeded under the same granted SQL role. Two-session business concurrency and real HTTP/JWT remain pending. Do not install the candidate until the required acceptance is complete. No client activation, production work or owner payment posting change is in this candidate.
