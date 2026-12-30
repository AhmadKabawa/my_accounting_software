# B-74 opening readiness and activation contract

Migration `106_b74_opening_readiness` applied to Supabase test as `20261229162840`. SQL before and after application and guarded rollback passed. No test signoffs persisted and REQUIRE_COST_ON_SALE remains N.

- `opening_readiness()` preserves the existing counters and adds `scope_branch_id`, `is_ready`, `missing`, and an opaque `snapshot` string. `opening_readiness(p_branch)` adds branch-scoped readiness. Variant catalog totals remain organization-wide. Shared/central warehouse and financial accounts are included in branch readiness. Party openings are organization-wide because their ledger entries have no branch key.
- `approve_opening_readiness` requires a signed-in actor with both accounting.manage and settings.manage, operating scope, the latest snapshot, a reference to review evidence, and positive attestation of sellable costs, account and party reconciliation, and zero balances. It records the approver and timestamp. Reviewers own the underlying evidence. Any change to the snapshot requires review before another activation.
- `set_opening_cost_policy` requires settings.manage and branch operating access when applicable. The settings trigger guards direct saves and removal of a disabling branch override under a global Y. A failed activation returns ERP22 with details OPENING_NOT_READY. Disabling remains allowed. Existing Y is not silently revoked after a later data change.
- Activation and approval take write-conflicting locks and use READ COMMITTED. A separate inventory writer demonstrably blocked activation before the setting changed. The rollback refuses to discard committed signoffs or remove the guard while the policy is enabled.
- COST_METHOD accepts LAST and AVG, as supported by the live cost resolver, and NEGATIVE_STOCK_POLICY accepts BLOCK. TIMEZONE remains unchanged. The repository specifies Asia/Damascus as the default but does not document an approved choice list. Owner decision pending on whether to adopt PostgreSQL IANA timezone names or an explicit business subset.
- Flutter should read readiness for the selected scope, preserve N as an available action, and map OPENING_NOT_READY after a failed save. Updating settings through the new RPC provides the explicit ERP16 contract; unauthorised direct table writes remain subject to RLS.

## Signed HTTP on test

| Role | Operation | Expected | Actual | Result | UTC |
|---|---|---|---|---|---|
| settings_reader | opening_readiness global | 200 | 200 | PASS | 2026-12-29T16:30:41.698737+00:00 |
| settings_reader | opening_readiness branch in scope | 200 | 200 | PASS | 2026-12-29T16:30:44.573136+00:00 |
| settings_reader | opening_readiness outside scope | 400 ERP16 | 400 ERP16 | PASS | 2026-12-29T16:30:48.002827+00:00 |
| settings_reader | set_opening_cost_policy | 400 ERP22 | 400 ERP22 | PASS | 2026-12-29T16:30:51.572965+00:00 |
| settings_reader | approve_opening_readiness | 400 ERP16 | 400 ERP16 | PASS | 2026-12-29T16:30:54.517614+00:00 |
| anon | set_opening_cost_policy | 401 | 401 42501 | PASS | 2026-12-29T16:30:57.550802+00:00 |
| settings_reader | logout | 204 | 204 | PASS | 2026-12-29T16:31:00.650220+00:00 |

The temporary actor, application user and role were verified absent after logout.
