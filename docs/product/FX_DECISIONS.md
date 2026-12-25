# FX decisions

## Phase 0 — Screen Design Brief

Purchase invoice form / composite document. Keep the existing document route,
header, line renderer, totals and guarded save lifecycle. Extract the exchange
rate controls only. Use the existing quote, currency, rate text, manual flag
and reason from form state. Retain the branch access check for fx.rate.manual,
Core fields, quote loading, unavailable and error states, validation and retry.
No new allocations, summaries, export, attachments, printing or transitions in
this refactor. No new exceptions. No changes to existing invoice data.

Use the existing fx/phase-0 ref verified identical to merge/ci-product-ui-fx.
Read migration statements from the test ledger only. Never replay applied fixes.

## Migration inventory

Move FX only, preserving file contents and suffixes. Apply in ascending order
on fresh environments, roll back in reverse dependency order only on copies.

| Previous | Current | Purpose |
| --- | --- | --- |
| 48 | 53 | Integrity |
| 49 | 54 | Immutability |
| 50 | 55 | Timestamp |
| 51 | 56 | Branch scope |
| 52 | 57 | Base currency |
| 20261225022343 | 58 | Policy and transfer |
| 20261225023209 | 59 | USER policy exclusions |

The ledger's original CREATE FUNCTION in 58 is preserved verbatim.
The unnumbered read scripts are inspection queries, never migrations. FX-58/59 acceptance tests use an existing auth-linked public.users fixture and roll back all test rows; they never create or retain auth accounts.


## Decisions requiring Finance-owner approval

- Confirm the global defaults `FX_MAX_DEVIATION_PERCENT=2` and `FX_MAX_AGE_HOURS=24`. The test project currently stores these values globally; this is not approval for production.
- Confirm stale approved quotes are warnings, not automatic blockers; a missing approved quote remains a blocker.
- Confirm manual override remains limited to purchase invoice drafts and requires `fx.rate.manual`, a reason and the configured deviation cap.

See [FX Phase 0 integrity](../backend/FX_PHASE_0_INTEGRITY.md) for the migration ledger and verification record.
