# Test-only verification 2026-12-29 (partial)

See [verification matrix](../../MIGRATION_VERIFICATION_2026-12-29.md). No new migrations applied. SQL sources are historical ledger exports, not instructions to reapply. No REST/JWT claims. Original pending paths remain for compatibility and because item 0 is not closed.

| Archive | State |
|---|---|
| 55b, 56b, 60, 61 | historical SQL + regression evidence |
| 91, 92 | historical SQL + test + proposed unexecuted rollback |
| 53, 54, 55, 56, 73 | test evidence only |
| 90 | ACL smoke + original numeric/role assertions succeeded with synthetic historical fixtures; posting RPCs not tested |
