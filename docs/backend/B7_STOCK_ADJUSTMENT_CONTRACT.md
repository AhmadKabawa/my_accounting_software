# B7 stock adjustment backend requests

### B7 — Stock count atomic save and posting guard (applied on test; SQL tested; REST/JWT unverified)

Already applied: `applied_migrations/2026-12-28/migrations/54_stock_adjustments.sql`; do not reapply. Atomic `save_stock_adjustment(p_id,p_header,p_items,p_expected_updated_at)` derives on-hand, returns identity/version and safe line projection, serializes UUID retries and rejects stale versions. Posting locks all counted balance keys (creates zero rows for missing keys transactionally) and returns `STOCK_CHANGED` as message STOCK_CHANGED with details JSON containing variant_ids; existing journal and movement logic retained. Run 54 tests on test DB, verify scoped JWT permissions, concurrent first-balance writes and original/reversal regression; rollback file restores the previous posting body.

### B7 — Cost projection access (separate backend request)

`stock_adjustment_items.unit_cost` is readable by anyone who can read the parent, including reversal rows. Omitting it from the UI projection does not protect it. Restrict direct cost access and expose only a permission-checked projection; review the direct draft DML path as part of this change.

The applied migration exposes a narrow stock_adjustment_balances RPC (on-hand only) for adjust-only users, since inventory_balances table RLS does not include inventory.adjust independently. It also exposes a document-scoped stock_adjustment_movements RPC excluding costs, since stock_movements does not independently grant inventory.adjust read.

Version conflict uses message ERP22 and details STOCK_ADJUSTMENT_VERSION_CONFLICT (SQLSTATE P0001); missing cost uses ERP22 with details item_id=…;variant_id=…. Keep the separate cost-projection request open.
