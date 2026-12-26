# B7 stock adjustment backend requests

### B7 — Stock count atomic save and posting guard (pending / not deployed)

Owner approval and application of `pending_migrations/54_stock_adjustments.sql` are required before merging INV-03. Atomic `save_stock_adjustment(p_id,p_header,p_items,p_expected_updated_at)` derives on-hand, returns identity/version and safe line projection, serializes UUID retries and rejects stale versions. Posting locks all counted balance keys (creates zero rows for missing keys transactionally) and returns `STOCK_CHANGED` with JSON variant_ids; existing journal and movement logic retained. Run 54 tests on test DB, verify scoped JWT permissions, concurrent first-balance writes and original/reversal regression; rollback file restores the previous posting body.

### B7 — Cost projection access (separate backend request)

`stock_adjustment_items.unit_cost` is readable by anyone who can read the parent, including reversal rows. Omitting it from the UI projection does not protect it. Restrict direct cost access and expose only a permission-checked projection; review the direct draft DML path as part of this change.

The same pending migration exposes a narrow stock_adjustment_balances RPC (on-hand only) for adjust-only users, since inventory_balances table RLS does not include inventory.adjust independently. It also exposes a document-scoped stock_adjustment_movements RPC excluding costs, since stock_movements does not independently grant inventory.adjust read.
