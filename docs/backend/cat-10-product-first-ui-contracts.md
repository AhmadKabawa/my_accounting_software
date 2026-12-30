# CAT-10 contracts needed by product-first screens

Contract requests for the backend owner. The UI uses the existing authorized
document flows until the corresponding capability is supported and verified.
The proposed fields describe data needs and do not select an endpoint name.

## Sales returns and product identities

Current source: `get_sale_return_context` supplies the original invoice
customer and `NO_CUSTOMER`. `create_and_post_sales_return` accepts the request,
warehouse, refund mode and original sale-item IDs. The existing credit flow
derives the customer from the authoritative original sale. The detail/context
item projections in [migration 59](pending_migrations/59_sales_history_returns.sql)
omit a stable parent product ID. The additive
[migration 94](applied_migrations/2026-12-29/94_cat10_sales_product_identity.md) supplies
these two identities when applied to a compatible v59 deployment.

- Read context: original customer ID and label, whether an authorized operator
  may assign a return-only customer, allowed refund modes with denial reasons,
  and active customer lookup by ID/name scoped to the sale branch. Keep a named
  invoice customer immutable. A readable but ineligible customer is distinct
  from an unknown or unauthorized customer.
- Submit: keep the current request ID, sale ID, warehouse, refund method,
  shift and selected line identities/conditions. For anonymous invoice credit
  accept one customer ID for the return only. Validate sale, sale item,
  customer eligibility and branch access inside one transaction. Keep the
  source invoice immutable and persist the beneficiary on the return plus the
  resulting credit/payment records.
- Output: return ID/number, refund amount and currency, payment/credit IDs,
  resolved beneficiary ID/label, and documented denial/conflict codes. Replays
  with the same request ID resolve to the same return. A different beneficiary
  with the same request ID must be rejected.
- Access: verify existing `sales.return`, operating access to the invoice
  branch and receiving warehouse, a server-checked entitlement to attach a
  customer for credit, and independent customer read/create permissions. The
  credit and customer association must be rejected when any required grant
  or scope is missing. Confirm exact permission codes before wiring the UI.
- Grouping: add nullable `product_id` and `variant_id` to sales history invoices,
  posted returns and return context items, alongside original sale/return item
  ID, localized display labels, SKU, color and size. Preserve item ID per entry
  for selection and refunds. Do not join historical lines on name or SKU. Return
  authoritative saved line totals, permitted amounts and their currency.

## Inventory balances by product

Current read source: `v_stock_available` pages variant/warehouse rows. The
existing branch-scoped CAT-10 rollup does not supply a warehouse-scoped,
product-paged ledger balance. A product may span several variant pages.
The UI can verify a bounded complete read for one explicitly selected product
and show available/reserved quantities by known variant unit within that scope.
This does not supply server product pagination or totals across filtered results.

- Input: authorized warehouse or allowed warehouse set, search, existing
  product/category/status filters where supported, sort with stable product-ID
  tie-break and pagination. Search by product and variant identifiers before
  paging. Derive effective warehouse scope on the server.
- Output: one record per product ID, name, authorized distinct variant and
  warehouse counts, on-hand/available/reserved amounts grouped by compatible
  unit and exact scoped product count. Distinguish zero, unavailable and missing.
  Return the exact scoped variant/warehouse keys, SKU and color/size for
  disclosure with the same quantity definitions. A SKU match must have
  documented semantics for whether the total is full-product or match-only.
- Access: enforce inventory read and every branch/warehouse scope server-side.
  Costs must follow the separate costs permission and remain absent otherwise.
  Ensure partial warehouse access cannot reveal hidden warehouse counts or totals.

## Product reorder defaults and variant exceptions

Current B9 read/write uses `v_reorder_levels` and `variant_reorder_levels` keyed
by warehouse and variant. That is not a durable product default with future
variant inheritance or an atomic authorized warehouse-set operation.

- Read the selected warehouse policy for product ID, effective default minimum
  and reorder quantities, per-variant overrides and their source, revision and
  authorized warehouses. Preserve an explicit null policy separately from a
  configured zero. Provide the resolved policy for active and newly added
  variants without requiring the client to duplicate the default per SKU.
- Write needs product ID, explicit warehouse ID or confirmed authorized
  warehouse set, default values or upsert/remove an override by variant ID,
  expected revision and request identity. Preserve existing overrides when
  the default changes unless the user explicitly clears them. Validate the
  quantity unit, scale and nonnegative ranges using the existing B9 rules.
- Output: committed policy/revision and exact affected warehouse/variant counts,
  skipped/ineligible scope and structured authorization or conflict failures.
  Scope validation and all intended changes must be atomic, including
  apply-to-all, with server-side concurrency checks.
- Access: preserve B9 inventory read and reorder manage permissions and require
  operating warehouse access for every write. Read-only warehouse access must
  never allow writes through apply-to-all. The UI can enable a new product
  work-panel operation only after this contract is delivered and verified.

### Related variant-paged inventory views

Low stock, in-transit and damaged stock also expose paged variant or movement
rows. If given a product-first index, return stable product IDs, authoritative
product counts and quantity partitions, with the exact warehouse, variant and
transfer-item or disposition key maintained for every child action. Preserve
current inventory and warehouse grants. A transfer or damaged action cannot
be inferred from a product total.

## Test deployment observed by the frontend follow-up

The connected test schema exposes the item identity fields and the two
`get_inventory_product_balances` modes. Catalog inspection verified the
signatures and projections. Live data and production deployment require their
own verification.

- `get_sale_return_context` sends `customer_assignment` with version 1,
  `allowed`, `denial_reason`, `can_search` and `can_quick_add`. Search uses
  active customers and parties under their existing SELECT policies.
  `quick_add_customer` returns the customer ID and whether it already existed.
  Submit `customer_id` only for anonymous invoice credit. The v1 return RPC
  applies the remaining paid ceiling to this credit and returns the resolved
  customer. The selected ID and request UUID stay fixed on an uncertain retry.
- `get_product_reorder_policy` accepts `product_id` and an optional
  `warehouse_id` in `p_query`. Version 1 supplies unit compatibility,
  warehouse write scopes/revisions and the selected default and variant sources.
  `save_product_reorder_policy` accepts the expected revision for each
  warehouse, a UUID, and a default change or variant override updates.
  Apply-to-all takes default changes only and excludes damaged warehouses.
  The service revalidates the target set and revisions inside its transaction.
- Frontend activation requires the verified version and response-scoped
  permissions. No SQL or merchant data was changed to verify these contracts.
