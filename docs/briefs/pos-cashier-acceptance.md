# POS cashier — owner review and manual acceptance
Base: 6661866e5. Branch: feat/pos-cashier. Migration 57 remains pending; do not merge/deploy before owner approval and isolated database checks.

## Redesign review gate (fix/pos-cashier-ux)
Base `34270b7f673eae9d99d6c4e5fafafcce3bdb1f92`. See [updated Brief](pos-cashier.md) and [phase 1 contract review](pos-cashier-ux-phase1.md). Acceptance below records the pre-redesign implementation; not evidence of passing the redesign. Pause after each of the five stages; no deployment/migration or merge without approval. Each of the eleven defects needs a failing regression before fix, then passing regression or an explicit non-reproduction report. Add 1920 width and 1366×768 (≥5 cart rows + pinned pay/total), focus/overlay-only Escape, disabled pay reasons, stable filters, hold ordering, continuous receipt preview and before/after actual screenshots to the checks. Real devices and signed JWT remain required.

## Prior implementation and decisions
- Standalone POS layout, shift opening/continuation, ordered scanner queue, Arabic keyboard candidate fallback, cashier/session-scoped encrypted local basket, catalog/category/colour/size search, variant matrix, line quantity/discount/removal/undo, allowed lists and invoice currency, price change review.
- Draft/held, payment preview/native/foreign tenders, typed server errors, atomic checkout, frozen same-UUID request, status check after uncertain response, receipt and shared print role; credit context is advisory and uses approved book FX for the limit.
- Blind count first, then expected/actual difference and reason; no cross-currency totals. Server rechecks under lock; manager branch-scoped closing and reversal history.
- Only a configured terminal cashbox and default bank account are permitted. Card, transfer and wallet are bank-backed methods, not device integration.
- Quick tender buttons are numeric increments, not claims about physical banknote denominations; the numeric keypad accepts arbitrary decimal values.
- Receipt copy uses clipboard; printer templates use shared renderer/receipt role at 58/80mm width with bounded pages. Actual thermal roll sizing, browser print dialog and Arabic glyphs require device verification.
- Pending requests remain frozen on unknown outcome. Only definite ERP rejection plus status NOT_FOUND unfreezes; no blind new UUID.
- Known limitation: FX preview and credit limit context may become stale; checkout locks and recomputes server settlement and refuses changed totals. No offline posting.

## Owner checklist (not yet run end-to-end)
- [ ] Open only assigned active terminal; default terminal and base currency first; no assignment case; manager sees only permitted branch.
- [ ] On 360/600/900/1200 widths, Arabic and English: cart scrolls while pay and total stay visible, no overlap, keyboard-only navigation, touch target size, contrast and dark/light.
- [ ] Real Arabic and English keyboard-wedge scans: AIM prefix, numeric, alphanumeric, repeated scan, unknown, high-frequency 100 items; verify ordering and focus restoration; measure warm latency under 300 ms.
- [ ] Search by barcode/name/SKU, category filters, variant matrix, unavailable/missing price, change colour/size, quantity/line removal/undo, other branches read only.
- [ ] Customer name/phone, quick add duplicate phone, allowed/suggested price list, invoice currency with approved FX, reprice differences, amount/percent discounts and cap, exceptional permission.
- [ ] Tax-inclusive/exclusive and currency rounding reconcile with posted sale; credit prior/new balances and limit warning; customer-free outstanding amount rejected.
- [ ] F8/Enter exact cash; two-currency tenders and cash change (also different change currency), insufficient drawer cash, no card change, partial/credit with due date.
- [ ] Timeout before and after commit, double-click, simultaneous tab/last stock, expired session and browser refresh. Verify same UUID, no duplicate sale/payment/stock, no anonymous unpaid sale.
- [ ] Hold/resume/reprice/delete; stock not reserved, basket persists, held warning on close.
- [ ] Print real 58/80mm roll, disconnect printer and retry; receipt stays posted, number/total/paid/change correct; Windows and web.
- [ ] Blind count all currencies, discrepancy reason, confirm, concurrent movement between review and close, reopen attempts denied, manager other cashier in branch, reverse with reason and intact journal history.
- [ ] Execute migration 57 SQL fixture in disposable DB only; verify grants, indexes, trigger compatibility, journal/stock/party balance rollbacks, exact errors, rollback with preserved history; then owner approval for production.

## Verification limits
The repository includes tests for decimal baskets, barcode normalization, FIFO scan recovery, checkout retry/status, responsive shell/RTL-LTR and rollback-only SQL fixtures. They are not a substitute for the live authenticated full-flow and physical-device checklist. Read current CI for the final commit, not a workflow from the base. No live migration or database fixture has been applied by this task.
