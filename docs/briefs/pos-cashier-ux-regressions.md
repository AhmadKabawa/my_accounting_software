# POS cashier — frontend RED evidence

Branch `fix/pos-cashier-ux`, no merge. RED checkout `b55e95b481342f1a26eb7e3a2a6c26dc8c4d4fe8`. [Flutter CI test run 52020931881](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52020931881).

Actual: Analyze/Chrome succeeded; all 14 new regression tests reproduced the intended failures:

| Regression | Actual RED | Shard |
|---|---|---|
| Dialog notice reactivity | Expected error, no widget | 0 |
| Catalog facet preservation | Red remained, Blue disappeared | 0 |
| Repeat scan selection | selected index 1, expected 0 | 2 |
| Close difference reason | explanatory text absent | 2 |
| Escape on sale | exit invoked once, expected zero | 1 |
| Search editing shortcut | quantity changed, expected unchanged | 1 |
| Credit customer requirement | explanatory text absent | 1 |
| Credit due date | explanatory text absent | 1 |
| Quick customer controller | disposed during closing | 3 |
| Reversal controller | disposed during closing | 3 |
| Quantity dialog controller | disposed during closing | 3 |
| Quantity input | AppMoneyInput still present | 3 |
| Raw reconciliation status/date | status code displayed | 4 |
| Customer list search | direct selectable customer absent | 4 |

Existing architecture guard also failed independently on unmodified POS workspace (`missing-operational-template`); owner approved PosLayout as a composite-document template only. Guard source and negative tests were committed separately in `43c3ef4bbc9f6101be6055810329ef0a869f7c86`. The receipt renderer RED test (60-line continuous roll) runs on the guard commit, before any receipt-renderer fix. No claim of green frontend tests until the subsequent CI run actually finishes.

The front-end candidate uses the revised pending RPC contract. Production has no public POS RPCs until the pending migration is approved/deployed; no fake runtime data. This phase does not redesign the full layout; Dart formatter, physical scan/print, checkout end-to-end and the acceptance size/theme matrix still require verification.

## Stop checkpoint
- On guard-only run [52022087664](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52022087664), analysis succeeded, the narrow PosLayout guard test and the registered-screen check were observed executing successfully. Ordinary heightless label negative test also passed. The 60-line receipt RED result and full GREEN were not yet observed at the owner-requested stop; the prepared receipt fix is included on the branch. No all-green claim.
- The owner explicitly asked to push all remaining work and stop while CI is active; the branch includes the prepared receipt change and latest pending SQL, but final CI/formatter, physical devices, end-to-end accounting suite and full layout acceptance are incomplete.
