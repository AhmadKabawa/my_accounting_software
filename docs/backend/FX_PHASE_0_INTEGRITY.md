## FX Phase 0 — Transaction-time exchange-rate integrity

### Migration history and recovery

The original FX files 48–52 were moved to 53–57 without changing their SQL.
The two already-applied ledger entries were recovered as 58 and 59. Never
replay an applied fix; the ledger statements are the source of truth.

| File | Ledger version | Purpose |
|---|---|---|
| 53 | 20261225010741 | Integrity and transaction-time rates |
| 54 | 20261225011114 | Rate immutability |
| 55 | 20261225011949 | Timestamp quote RPC |
| 56 | 20261225012537 | Branch-scoped quote access |
| 57 | 20261225012957 | Base-currency override guard |
| 58 | 20261225022343 | Policy settings and transfer integrity |
| 59 | 20261225023209 | Exclude USER policy rows from settings RLS |

All seven migration files match their recorded ledger statements by MD5
fingerprint in test project `mgtkjmkaydqrugvhplci`. Migration 58 preserves the
original function bodies from the ledger and checks their preflight
fingerprints. No applied migration was replayed.

### Behavior retained

- Operational FX values resolve from the latest approved quote available at
  the document timestamp; client values are validated at 8-decimal wire
  precision and the full database rate is persisted. Base currency is exactly
  `1`.
- Manual rate insertion requires `fx.rate.manual`; non-manual sources and
  approval/stop require `fx.rate.manage`. Saved rate history is immutable;
  corrections require a new row.
- Purchase invoices use invoice-local end-of-day quotes, stale warnings and a
  guarded manual override with reason, server-owned reference metadata and the
  configured deviation cap.
- Timestamped payment and other transaction flows use timestamp-scoped quotes.
  Sales, expense, purchase, payment-line/allocation and transfer guards retain
  their transaction-time and currency-direction checks.
- Policy settings ignore USER-scoped overrides. RLS prevents USER policy rows
  from being read, inserted, updated or deleted, including by
  `settings.manage` users.

### Verification

- SQL acceptance scripts 53, 58 and 59 passed on the test project. The 53
  suite covers rate ordering, stale quotes, RLS permissions, immutable rows,
  purchase overrides, sales/expense/payment guards, large cross-currency
  amounts, transfers and preservation of purchase invoice 28.
- FX-58 verifies that a USER-scoped deviation value cannot override the
  global default while a BRANCH-scoped override still takes precedence. It
  also posts a cross-currency transfer inside the rollback transaction and
  verifies its two financial movements, FX gain line and balanced journal.
  FX-59 verifies manager-level SELECT/INSERT/UPDATE/DELETE exclusion for
  USER-scoped policy settings.
- SQL acceptance fixtures run inside rollback transactions. The 58/59 tests
  reuse an existing auth-linked user; the 53 suite creates only transaction-
  scoped test fixtures. No persistent test users, transfer records or settings rows were added.
- The test project currently has global `FX_MAX_DEVIATION_PERCENT=2` and
  `FX_MAX_AGE_HOURS=24`. These defaults still require Finance-owner approval.

### Decisions requiring Finance-owner approval

1. Confirm the global defaults of 2% maximum deviation and 24 hours maximum
   quote age. Recommendation: retain them as global defaults with branch
   overrides only.
2. Confirm stale approved quotes are warnings rather than automatic blockers.
   Missing approved quotes remain blockers.
3. Confirm manual override remains limited to purchase invoice drafts and
   requires `fx.rate.manual` plus a reason within the deviation cap.

### Not yet verified

Real PostgREST HTTP/JWT role matrix, browser/desktop/mobile runtime and visual
review, and production rollout have not been performed. Local Flutter/Dart
executables are unavailable. Flutter CI for the latest branch head
`8d135f466e0eb1ec59530780f654b1c32c3d7238` is queued; CI passed on the original
phase-0 head. Purchase invoice 28 remains unchanged. No production migration or
operational invoice/payment was changed.
