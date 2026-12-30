# Test-only verification 2026-12-29 (partial)

See [verification matrix](../../MIGRATION_VERIFICATION_2026-12-29.md). B-61 migration 93 applied to test only (20261229034714); historical ledger exports are not new applications. SQL sources are historical ledger exports, not instructions to reapply. REST/JWT verified for B-61 (38 cases) and PUR-04 (53 cases), see [JWT matrix](../../JWT_MATRIX_2026-12-29.md). Original pending paths remain for compatibility and because item 0 is not closed.

| Archive | State |
|---|---|
| 55b, 56b, 60, 61 | historical SQL + regression evidence |
| 91, 92 | historical SQL + test + proposed unexecuted rollback |
| 53, 54, 55, 56, 73 | test evidence only |
| 90 | ACL smoke + original numeric/role assertions succeeded with synthetic historical fixtures; posting RPCs not tested |

| 93 B-61 | migration applied; SQL rollback dry-run and post-apply tests; 38/38 HTTP; rollback file + cleanup evidence |

| 94 PUR-04 | applied to test (20261229040319); eight SQL scenarios pre/post, rollback restored baseline, ACL/hash verified; 53/53 signed HTTP including concurrent posting; scoped cleanup verified |
