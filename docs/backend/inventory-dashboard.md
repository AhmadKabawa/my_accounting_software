# Inventory dashboard · migration 150 (pending, no live deployment)
POST get_inventory_dashboard(p_query jsonb), authenticated invoker under RLS.
Requires auth.uid, inventory.view, can_access_branch(branch_id), nonempty warehouse_ids
checked as a set against active permitted sites. Single central selection additionally
requires warehouse.central.access. Invalid or partial scope fails the whole section.
See [metric matrix](../briefs/inventory-dashboard.md). Effective levels from migration 117
also cover missing balances. No quantity aggregation, cost columns, writes or new indexes.

section = stock | transfers | drafts | activity. Optional metric for stock
(available/depleted/damaged/low) or transfers (incoming/outgoing/transit).
limit 1–50, offset for metric lists. Activity requires from inclusive and until exclusive
as UTC instants spanning at most 31 days. Snapshot calls ignore movement boundaries.
Response includes scope IDs, branch_id, as_of, complete (statement succeeded for scope),
rows (bounded preview), stock and transfer counts, sites and total for metric paging.
Different statements can observe concurrent writes. Transfer counts require two visible
endpoints. Product rows link to one matching location, preferring balance evidence.
Primary HTTPS product images only for low rows. No recommendation or valuation. Inactive locations rejected.
Before release test 150 on an isolated CAT-10 schema with real JWTs and inspect query
plans for large ranges. Roll back with 150_inventory_dashboard_rollback.sql.
