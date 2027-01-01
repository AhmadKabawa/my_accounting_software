# Screen Design Brief · /inventory · Report/dashboard

Branch 9. Daily decision: which location needs stock, which document is waiting, what moved?
Keep Shell branch selection. Show the branch name, all authorized active branch locations
or one named location, a separate central choice per authorized site, refresh and server time.
The first permitted sidebar child wins for transfer/count-only users. Never start a report for them.

## Metric contract

All rows require inventory.view, branch read and warehouse read. Central additionally
requires warehouse.central.access. Snapshot at statement time. Counts over the whole scope,
never sums of location counts. No monetary fields or additive quantity totals.

| Decision | Count and source | Inspect |
|---|---|---|
| Can sell | distinct products with positive v_stock_available.quantity_available at sellable non-DAMAGED sites | product balances |
| Out | distinct products with balance evidence or an effective level at sellable sites and no positive available variant anywhere in selected sellable scope | product balances or reorder policy |
| Replenish | variant × warehouse where v_reorder_levels.below_min including equality, CAT-10 117 override before same-unit default, missing balance per view | descending proportional deficit, then stable IDs, open levels |
| In transit | distinct IN_TRANSIT stock_transfers touching scope, once even if internal, separate incoming/outgoing per site | existing document |
| Damaged | distinct products with positive on-hand at DAMAGED sites only, never discrepancies or loss | site balances |

Use a narrow invoker RPC because get_inventory_product_balances(jsonb) pages products
and v_stock_in_transit pages lines. Neither supplies these groupings. Require visibility of
both endpoints for transfer comparisons. DRAFT/APPROVED/IN_TRANSIT and DRAFT
adjustments are read-only queues under existing TransferScope and CountScope.
Latest movements use device calendar bounds only. Quantity strings stay per variant/unit.
Inspect exact paged populations before opening original records. No invented URI filters.

## Layout and review

DashboardTemplate.sections owns scrolling. AppCard, AppText, Core controls and spacing.
Keep status labels with icons, natural height, focusable actions and directional alignment.
Reflow from stacked groups on phone to wrapping metrics and wide location comparisons
on tablet/desktop. Follow with short prioritized queues and activity. No CRUD, export,
valuation, or AppCountChart from a truncated feed. No independent branch selector.
Separate loading, confirmed zero/empty, failed retry and denied scopes. Clear results
on scope changes. Verify late completions, 360/600/900/1200/1366, both locales and themes.
No local Flutter, Dart or psql detected. CI and isolated SQL evidence tracked separately.
