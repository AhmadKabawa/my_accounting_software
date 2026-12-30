# Signed HTTP acceptance · 2026-12-30 UTC

Only test project `mgtkjmkaydqrugvhplci`. Anonymous used the publishable key alone. Three isolated test users completed Auth password grants (HTTP 200). Two separate logins for the authorized user issued different tokens. All calls used the real gateway and PostgREST. The authorized actor was a non-admin with scoped business permissions on branch A. The limited actor operated branch B, including inventory.view and finance.manage, without costs.view, pricing.manage or parties.manage. The denied actor had no role. No access tokens, actor identifiers, credentials or customer data are recorded here.

## Initial sample

Cells show HTTP status with SQLSTATE on error or row count for a list. A bare 200 is a scalar, object or null. A successful empty read does not prove access to populated records. Cost and balance views used limit 1. Owner search requested embedded party fields and related-name ordering. Owner history requested embedded lines. Receipt lookups used new request keys. Both initial POS calls targeted a terminal without the caller's own shift.

| Request | Anonymous | No role | Branch B | Branch A |
|---|---|---|---|---|
| `v_sale_items_costs` | 401 / 42501 | 200 / 0 | 200 / 0 | 200 / 1 |
| `v_stock_movements_costs` | 401 / 42501 | 200 / 0 | 200 / 0 | 200 / 1 |
| `v_purchase_items_costs` | 401 / 42501 | 200 / 0 | 200 / 0 | 200 / 1 |
| `v_transfer_costs` | 401 / 42501 | 200 / 0 | 200 / 0 | 200 / 1 |
| `v_financial_account_balances` | 401 / 42501 | 200 / 0 | 200 / 0 | 200 / 1 |
| `owners` | 401 / 42501 | 200 / 0 | 200 / 1 | 200 / 1 |
| `owner_history` | 401 / 42501 | 200 / 0 | 200 / 0 | 200 / 0 |
| `owner_active_share` | 401 / 42501 | 400 / ERP16 | 200 | 200 |
| `recover_purchase_return_drafts` | 401 / 42501 | 400 / ERP16 | 400 / ERP16 | 200 / 0 |
| `get_money_transfer_draft_receipt` | 401 / 42501 | 400 / ERP16 | 200 | 200 |
| `get_owner_payment_draft_receipt` | 401 / 42501 | 400 / ERP16 | 400 / ERP16 | 200 |
| `search_inventory_picker_variants` | 401 / 42501 | 400 / ERP16 | 400 / ERP16 | 200 / 2 |
| `list_variant_price_history` | 401 / 42501 | 400 / ERP16 | 400 / ERP16 | 200 / 0 |
| `suggest_party_role_code` | 401 / 42501 | 400 / ERP16 | 400 / ERP16 | 200 |
| `pos_catalog_products` | 401 / 42501 | 400 / ERP16 | 400 / ERP16 | 400 / ERP16 |
| `pos_catalog_favorite_products` | 401 / 42501 | 400 / ERP16 | 400 / ERP16 | 400 / ERP16 |
| `branch2` | 401 / 42501 | 400 / ERP16 | 400 / ERP16 | 400 / ERP16 |
| `wh5` | 401 / 42501 | 400 / ERP16 | 200 / 2 | 400 / ERP16 |
| `preview` | 401 / 42501 | 400 / ERP16 | 400 / ERP16 | 200 / 1 |

The first picker targeted A. `wh5` targeted B and reversed the visibility. `branch2` targeted B recovery. Its limited actor lacked costs.view, so this check alone cannot distinguish the permission gate from the branch gate.

## Concurrent clients and receipts

Intervals are overlaps of client HTTP windows, including gateway latency. They do not measure simultaneous execution time in PostgreSQL.

- Owner creation returned 401/42501 anonymously, 400/ERP16 for both restricted accounts and 200 for the authorized actor. Two authorized sessions updated the same owner revision (3.355 s overlap). One returned 200 and the other 400/ERP33.
- 125 and 126 each returned 401/42501 anonymously and 400/ERP16 for both restricted actors. Two sessions submitted identical request IDs and bodies. In each pair both returned 200, with exactly one replay, one matching document ID, and a matching independent receipt. The transfer pair overlapped 3.619 s, the bank owner voucher pair 3.990 s. Changed retries returned 400/ERP22 with TRANSFER_REQUEST_CONFLICT and OWNER_DRAFT_REQUEST_CONFLICT. This sample covers concurrent saves and subsequent reads. A discarded reply is tested separately.
- Two customer suggestions and two supplier suggestions were distinct within each pair (3.586 and 3.533 s overlap). Manual first use succeeded. Saving another party with that suggestion hit 409/23505 on the correct role-code constraint in both cases. Both failed-party queries returned zero rows. The original form with a distinct suggestion then saved successfully.

## Catalog HTTP

- Inventory pagination returned 2 + 2. A query on the later SKU with its favorite ID and limit 1 found the exact row. History returned two descending two-row pages using the last audit ID as the exclusive cursor.
- Preview deduplicated the target and returned 17.23 for 17.23494. Zero was rejected with ERP22, but 0.00001 returned zero. Price policy remains open.
- Opened a dedicated terminal with a zero opening count for the authorized actor. Three ordinary pages at offsets 0/2/4 matched all fields of the corresponding null-filter pages. Six distinct products were returned. A repeated last-page favorite was returned once at limit 1 and an empty array returned zero.
- Single HTTP elapsed samples in seconds, including process startup and network, were 3.878–3.893 for ordinary pages and 2.171–2.252 for null filters. The later favorite and empty cases took 5.107 and 2.579. Parallel requests and cache state preclude interpreting these as a speedup. See [separate SQL evidence](catalog/CATALOG_ACCEPTANCE.md).
