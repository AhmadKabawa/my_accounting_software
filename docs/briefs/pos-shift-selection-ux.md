# POS shift selection — Screen Design Brief

- Route/scope: `/pos` before a cashier shift is selected; `PosShiftOpen` inside the registered POS workspace.
- Classification: utility workflow embedded in the POS composite-document workspace; not a CRUD list or a new transaction engine.
- Primary task: select an assigned terminal, enter opening cash by server-provided currency, and open a shift. Secondary tasks: resume an owned open shift or close an authorized visible shift.
- Data contract: branch-scoped `snapshot.posTerminals`; `c.sessions` filtered by terminal branch; `pos_opening_currencies(p_terminal)` supplies currency IDs; `pos_open_shift` remains the only open action. No invented counts or terminal metadata.
- Permissions: opening requires `c.allowed`; resume additionally requires own cashier session and `sales.create`; close requires `reconcile.cash`. Existing branch scope is retained.
- Layout: existing `PosLayout` owns the workspace. Within its pre-sale pane, the assigned-scope shift list comes first, own shift first. Terminal cards show real name/code, selection mark and semantics. Opening balances use the server currency collection, on a dedicated section. `FormActionBar` holds the opening action outside the body scroll. The existing reconciliation and route actions stay with the workspace.
- Capabilities: search, sort, summary counts, breadcrumb, alternative views and wizard steps No, because the task uses the assigned terminal set and server session ordering at the workspace root. Scoped opening inputs, responsive wrapping, one body scroll, fixed submit, independent currency retry and separate loading/empty/busy/denied states Yes. No additional transaction action or exception.
- Preserve: default terminal preselection, stale-request guard, UUID idempotency, decimal parsing, permission gates, session resume/close semantics and reconciliation history.
- Scope safety: clear previous terminal controllers immediately on selection change. Accept a currency response only for the current request and scoped terminal. Retry that terminal in place. Keep UUID and opening values after a failed submit; allocate a new UUID only when choosing a different terminal. Invalidate the form if its branch or user changes.
- Advisory review: use visible checks and selected semantics, Core touch controls, wrapped labels, text scaling and directional layout. Currency amounts have a clear association with their own currency label. No discretionary owner decision is needed for the layout.

```text
Wide:   [Workspace header / navigation]
        [Allowed shifts, own first / Resume]
        [Terminal choices] → [Opening balance for each currency]
        [Fixed Open shift] [Existing workspace notices / reconciliation]
Narrow: [Workspace header] → [Allowed shifts] → [Terminal cards]
        → [Currency fields or retry] → [Fixed Open shift]
```
- Verification plan: POS widget regression for section hierarchy, terminal selection, loading currencies and stale-value clearing; formatter/analyzer and POS regression suite; CI on the pushed SHA. No live database or visual screenshot claim without those capabilities.
