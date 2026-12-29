# Server sorting for cost and pricing lists

Applied on test via [92](../migrations/92_list_server_sorting.sql); SQL tested, REST/JWT unverified. Product: updatedAt/productName; pricing: priority/name or null (default); cost history: date/product.

| List | Current backend contract | Requested sorting |
|---|---|---|
| Cost adjustment history | `get_cost_adjustment_batches` groups visible adjustments and paginates by descending `batch_cursor`. The cursor comparison and order are fixed. | Allow adjustment date and product ID as sort keys, with ascending or descending direction. The cursor must carry the selected sort value and the existing batch cursor. |
| Product costs | `get_product_cost_page` accepts `p_ascending` for `updated_at`. Its product-name query and grouped totals are computed before paging. | Allow product name alongside last update, sorted before offset and limit. Use product ID as a stable final tie-breaker. |
| Pricing rules | `list_pricing_rules` applies a fixed system, forced, priority and ID order before limit and offset. | Allow rule priority and name, with rule ID as the final tie-breaker. Keep the existing default when no sort key is provided. This is list presentation only and keeps pricing rule evaluation order intact. |

Preserve the current permission checks, filters, count semantics and response shapes. Validate ascending and descending order across page boundaries with equal sort values. Verify that restricted users receive the same scoped records and counts as with the existing order.

Contracts: [cost history](../../../reference_migrations/45_cost_batch_scope_names.sql), [product costs](../../../reference_migrations/51_product_currency_display.sql), and [pricing rules](../../../pricing_migrations/pr04_rule_rpcs.sql).
