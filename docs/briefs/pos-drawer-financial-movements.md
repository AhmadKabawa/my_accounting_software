# POS drawer movements — Screen Design Brief

`/pos/sale` is the registered composite cashier workspace using Core `PosLayout`. Close is an existing embedded two-step operation (blind count, then review and confirm). The change addresses S18, S32-AC2 and S65 through the existing close dialog and posting RPCs.

| Section | Included | Contract |
|---|---|---|
| Blind count | Required | Currency and counted amount per eligible cash account. Use the existing keypad over `AppMoneyInput.amount`; the cashier must enter each count before submitting. |
| Review and close | Required | `pos_expected_cash` records the attempt UUID and returns account, currency, counted, expected and difference amounts. Present server values with `Money`. The difference reason is required when the server reports a difference. `pos_close_shift` confirms the latest attempt under a shift lock. |
| Recount | Required when cash moved | `ERP22` with detail `POS_RECOUNT_REQUIRED` returns the dialog to blind entry. Enter fresh amounts and a reason, then submit a new UUID. A retry of the same submitted count preserves its UUID and its input. |
| Guarded actions | Required | Existing Core `AppButton` and confirmation dialog, with buttons disabled while a server request is active. The server checks `reconcile.cash`, branch scope, shift ownership or `pos.manage`, and the permission required for each finance RPC. |
| Loading, error and empty | Required | Existing `AppLoadingIndicator` and `PosNotice` use the Core inline banner. With no cash currency, review is disabled. A stale count hides the review and clears the amount fields. |
| Optional sections | Omitted | No independent routes, skippable steps, resumed submissions, filters, exports, or dashboard. The legacy audit is the SQL report linked from the migration note. |

Desktop and phone follow the same reading order. The existing dialog has one scrollable body and fixed actions. The money input and shared buttons retain their keyboard and touch affordances. The UI test exercises English LTR at desktop width and Arabic RTL at phone width with enlarged text. The existing screen registry entry covers the workspace and embedded close flow.

Finance movements in the eligible cash account attach at posting to the authenticated actor's own open shift. Reversals follow the original ledger line while its shift is open. The count snapshot stores the number of cash movements, so offsetting entries also invalidate it. See the [database and test record](../backend/applied_migrations/2026-12-28/README.md).

## Local verification

The cashier dialog and recount tests passed with the real repository error mapping in English LTR on a desktop-sized viewport and Arabic RTL on a 390-wide viewport with 1.5× text. The tests cover the transition back to blind entry, the reason prompt, a new attempt UUID, and visibility of the next server review. The documentation and translation guards passed. Physical device interaction and a live Flutter-to-Supabase UI session were outside this verification.
