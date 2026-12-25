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
