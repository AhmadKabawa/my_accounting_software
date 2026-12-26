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
- FX-71 supersedes the earlier reason requirement: a distinct manual purchase-invoice quote requires `fx.rate.manual` and the configured deviation cap; its reason is optional. The required cost-adjustment business reason remains separate.

See [FX Phase 0 integrity](../backend/FX_PHASE_0_INTEGRITY.md) for the migration ledger and verification record.


## Phase 1 — Quote model and document snapshots

- Canonical input is always 1 USD = X foreign currency. The legacy exchange_rates.rate column mirrors book_quote; new rows must satisfy buy_quote <= book_quote <= sell_quote. Existing rows were backfilled with all three values equal to rate. The immutability trigger was disabled only for this one backfill, with audit and updated_at triggers also suppressed to avoid false history, then all three triggers were re-enabled in the same migration.
- Operational quote lookup selects only approved USD-to-foreign rows available at the transaction timestamp, ordered by rate_date DESC, id DESC. Reverse-direction rows remain in the database as history and are not operational quotes. The list reads canonical USD history through a read-only view.
- fx_quote stores the canonical local-units-per-USD quote; legacy exchange_rate remains its old reciprocal meaning. New document snapshots store fx_quote, fx_side, fx_rate_id and fx_at. Existing documents, including purchase invoice 28, remain empty and unchanged.
- fx_side reads FX_SIDE_<OPERATION> from GLOBAL only; otherwise it uses the fixed operation map. Branch and USER values do not override the global operation policy.
- Cross-rate display is read-only and uses buy(A->B)=buy_B/sell_A and sell(A->B)=sell_B/buy_A; book uses book_B/book_A.
- Generic cash expenses use BOOK_VALUATION=BOOK because the agreed SELL mapping is explicitly EXPENSE_SALARY. Payroll-specific salary expense will use EXPENSE_SALARY in Phase 5.
- A return/reversal copies its source FX snapshot. If the source predates snapshots, the new reversal stores a BOOK fallback derived from the source legacy exchange_rate; the old source document itself remains untouched.
- The editor stores a local date/time converted to UTC at save. The table still stores its existing rate_date timestamp.

## CI repair — existing FX editor and list

- Keep the existing CRUD list and CrudEditorDialog; no route, list capabilities,
  fields, data contracts or lifecycle changes. Retain loading/retry/empty/error,
  approval/manual permissions, duplicate behavior and the existing filters.
- Fix the AppKey extension import, localized currency validation, bidi escapes,
  and use existing spacing tokens. No Core change, exception or guard change.
- Preserve viewer-only tests and separately verify manager approval access.

## Phase 2 — Screen Design Brief

Keep existing cost editor (CRUD entity editor), pricing list, purchase composite
and balances read-only list. No route, filter, permission, lifecycle or data
mutation changes from the Core widgets. Reuse AppTextField, CoreEntityPickerField,
AppText and AmountFormatter. The owner supplies resolved quote and equivalent;
no quote is synthesized. Show unavailable for foreign currency without quote;
base hides the quote row. Existing loading/retry/empty/error behavior remains.
No additional view modes, export, bulk, duplicate or action flows.

Cost adjustments resolve the operation side and store the canonical quote and
book quote separately; valuation divides by book (manual uses supplied quote).
Preserve four-argument RPCs and add explicit seven-argument overloads. Historic
cost adjustments stay null; rollback refuses to erase recorded snapshots.

Cost editor retains its required adjustment reason as the business reason. The manual FX override reason is a separate optional audit field. Only users with fx.rate.manual may enter a distinct manual quote.
The server remains authoritative; the client checks the exact percentage boundary.
Cost preview results are extracted to preserve the presentation size guard.

## Phase 3 — Screen Design Brief

Existing system settings route: two grouped sections for resolved display
preferences and global FX operation policy. Preserve current settings lifecycle.
Load USER, BRANCH, GLOBAL in that order; current scope visible. Only the current
user may save their own override, with server currency/pair and mode validation.
Policy editing requires settings.manage, server validation, confirmation and
busy guard; viewers see current sides. Reuse AppCard, AppButton, AppText,
CoreEntityPickerField and fixed mode selectors. Show loading, server failure,
retry and saved effective values; no new list, bulk, duplication, audit or export.
A quick swap edits only the local draft until explicit Save.
The global USD/SYP pair is switched as authorized; existing documents untouched.
AppMoneyText renders supplied secondary values as hidden, both, or a dotted
tap tooltip. It never recomputes historical money or persists converted prices.

## Phase 4 — Screen Design Brief

Keep existing product/label print panel and selection lifecycle. Default
selection comes from server-resolved display preferences; per-job override
does not save preferences. Preserve blocked, restricted, missing, retry and
print outcomes. Purchase posted details add one guarded print action and a
shared form dialog for one or two currencies; only cost viewers with branch
access may print. Use existing PrintComposer and PrintDocumentService, no new
printer transport, sale route, template editor or persisted invoice changes.
A4 pages contain original line costs and totals, plus selected historical
equivalents in the summary. Old records without a stored quote time show
unknown time, not a current invented rate. Product prices use server conversion
with source/target quote dates. New wrapper preserves existing print RPCs
because the test project still has the older four-argument implementation.


## FX-71 — Operation selection and audit decision

- Purchase drafts store the selected `side`, `quote` and `rate_id` in `purchase_invoices.fx_selection`. Supported sides are `BUY`, `BOOK`, `SELL` and `MANUAL`.
- Cost audit snapshots add `cost_adjustments.fx_manual_by` and `fx_reference_quote`; the former records the actor, the latter the approved reference quote when available.
- A distinct manual quote requires `fx.rate.manual` and the inclusive configured deviation bounds. The manual FX reason is optional; the purchase/cost business reason remains governed by its own requirement.
- This is an explicit change from the prior Phase 0 decision requiring a reason for manual invoice overrides. The change is recorded by applied migration `fx_rate_field` (`20261226000932`).
