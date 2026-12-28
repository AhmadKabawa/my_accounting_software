# B6 / INV-02 — transfer draft contract (pending; not deployed)

- [SQL 60](pending_migrations/60_stock_transfer_draft.sql), [rollback](pending_migrations/60_stock_transfer_draft_rollback.sql), [SQL tests](pending_migrations/60_stock_transfer_draft_tests.sql): owner-run only. Validate SECURITY INVOKER grants, RLS, stale versions, locks, UUID recovery and JWT in an isolated database. No client fallback writes.
- The documented transfer table has requested_at but no creation timestamp; show request date (or unavailable), not an invented creation date. Request a real creation timestamp and cancellation actor/date if required.
- v_transfer_costs omits a currency identifier; suppress monetary values until the server confirms the currency of both unit_cost and loss_value. Do not query costs without costs.view.
- v_stock_available may be unavailable to transfer-only grants; missing rows or denied reads are unknown, not zero. Require scoped availability for approval, not draft save. Verify destination visibility and active warehouses; fail closed for DAMAGED when its branch/active state cannot be established.
- Following an uncertain save or transition, read by UUID/id; do not automatically replay. Explicit document review required. Verify REST/JWT/RLS and authenticated column grants on the test project.
