# POS shift selection — Screen Design Brief

- Route/scope: `/pos` before a cashier shift is selected; `PosShiftOpen` inside the registered POS workspace.
- Classification: utility workflow embedded in the POS composite-document workspace; not a CRUD list or a new transaction engine.
- Primary task: select an assigned terminal, enter opening cash by server-provided currency, and open a shift. Secondary tasks: resume an owned open shift or close an authorized visible shift.
- Data contract: branch-scoped `snapshot.posTerminals`; `c.sessions` filtered by terminal branch; `pos_opening_currencies(p_terminal)` supplies currency IDs; `pos_open_shift` remains the only open action. No invented counts or terminal metadata.
- Permissions: opening requires `c.allowed`; resume additionally requires own cashier session and `sales.create`; close requires `reconcile.cash`. Existing branch scope is retained.
- Layout: one scroll owner within the existing `PosLayout` pane. Open shifts appear first as independent cards. Terminal choices form a wrapping, selectable card group; opening balances and the primary action follow only after a terminal is selected and currencies load. AppCard provides spacing and selected semantics; Core spacing tokens only.
- Capabilities: search No (small assigned terminal set, no query contract); sort No (server order/default preference retained); summary cards No (no authoritative terminal counts); alternate views No; breadcrumb No (workspace root); responsive wrapping Yes; loading/error/empty/busy states Yes; retry remains the existing controller-level notice/reload path; localized labels/date formatting Yes.
- Preserve: default terminal preselection, stale-request guard, UUID idempotency, decimal parsing, permission gates, session resume/close semantics and reconciliation history.
- Regression fix: clear previous terminal's currency controllers immediately when changing terminal, so a failed currency load cannot leave stale opening balances available for another terminal.
- Verification plan: POS widget regression for section hierarchy, terminal selection, loading currencies and stale-value clearing; formatter/analyzer and POS regression suite; CI on the pushed SHA. No live database or visual screenshot claim without those capabilities.
