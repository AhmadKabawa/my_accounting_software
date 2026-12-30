# CAT-10 product balances contract

`POST /rest/v1/rpc/get_inventory_product_balances` takes one `p_query` object.
Omitting `mode` uses `products`. Request `variants` with `product_id` for the
expanded row. Both return `{count, rows}`, with a count for the selected mode
and filters before pagination.

| Query key | Meaning |
| --- | --- |
| `warehouse_ids` | Optional subset of visible warehouses. Omit for all visible warehouses. Empty array returns no rows |
| `product_id`, `variant_id`, `unit_id` | Optional exact identity filters |
| `damaged` | Filter to damaged warehouses when true |
| `search` | Literal, case-insensitive substring on visible product/variant name or SKU |
| `sort`, `ascending` | Products can sort by `name`, `variant_count` or `quantity`. Quantity sorting requires an explicit `unit_id`. Product ID breaks ties |
| `offset`, `limit` | Defaults 0 and 25. Limit clamped to 1–100 |

The search chooses products. When a visible SKU or variant matches, the parent
includes every balance for that product within the explicit warehouse, variant,
unit and damaged filters. Pass those same filters to page its children.
Children have fixed variant-ID/warehouse-ID ordering.

Products include `product_id`, `product_name`, the distinct `variant_count` and
`warehouse_count`, `balance_count` and `quantities`. Each quantity group includes
`unit_id`, `unit_name`, `unknown_unit_variant_id`, `quantity_on_hand`,
`quantity_reserved` and `quantity_available`. Unknown units are kept separate
per variant. Decimal quantities are returned as text. No balance row means
the product has no balances in scope. A present zero is distinct from absence.

Children include the original product/variant/warehouse IDs, labels, SKU,
color, size, unit, on-hand/available/reserved quantities and minimum.
The RPC follows the existing availability view and its base-table RLS.
It also requires `inventory.view` and explicitly checks warehouse access.
The API returns only visible-row counts and carries no cost fields.

Verify the migration against a disposable database before deployment, including
the deployed inventory view's grants, warehouse scopes, distinct counts,
mixed units, filters, out-of-range pages and plans for production row counts.
Run the [fixture probe](tests/95_cat10_inventory_product_balances_tests.sql) with
an actor who can view part of the test inventory.
Rollback drops only this new read function. This contract covers balances.
