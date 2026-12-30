# 130 Catalog price history (CAT-10)

The test database's `variant_prices.trg_audit` runs `erp.audit_row` after INSERT, UPDATE or DELETE. It captures typed row snapshots and the authenticated actor UUID. At discovery the test history contained 153 CREATE events. All carried numeric new amount and currency, none carried old amount or currency, and nine carried actor IDs. No deployed UPDATE or DELETE event was present in that sample.

## Read contract

- [Candidate](130_catalog_price_history.sql) adds `list_variant_price_history(p_product_id,p_variant_id,p_price_list_id,p_before_audit_id,p_limit)`. Product is required, variant and list are optional, and the limit is 1–100 (default 25). Scoped rows sort by descending audit ID. To resume, use the last returned ID as the exclusive upper bound of the next page.
- The function is SECURITY INVOKER and requires both `pricing.manage` and `audit.view`. Existing audit, product, variant and user RLS continue to apply. The username comes from the visible `users` row. On this schema that permits the caller's own username or another username through `users.manage`. For an invisible or missing user the result is null.
- Results expose event ID/time/action, price/variant/list IDs, exact old and new amount as decimal text, their corresponding currency IDs and the authorized username. CREATE omits old values. DELETE omits new values. The function reads both actual snapshots for amount/currency UPDATE and excludes validity-only and cross-variant/list updates. A newly inserted price version is its own CREATE event. Its previous value is unavailable through that event.
- Scope uses an existing visible variant and its current product. These audit snapshots do not contain a historical product ID. History of a removed variant cannot be mapped to a product by this contract. The endpoint projects no audit JSON, reason, IP address or actor UUID.

## Verification

On 2026-12-30 the candidate, [fixture](130_catalog_price_history_tests.sql) and [targeted rollback](130_catalog_price_history_rollback.sql) ran in one rollback-only transaction on `mgtkjmkaydqrugvhplci`. Synthetic price writes used the deployed audit trigger. Verified exact large decimals and both currency IDs, null CREATE predecessor, product/variant/list scoping, exclusion of validity-only edits, descending-ID pagination, anonymous ACL and missing-permission denial, self/authorized actor names, and null name for an authorized peer without user visibility. The rollback revoked client EXECUTE on the new endpoint alone. The transaction returned `CAT10_PRICE_HISTORY_SQL_AND_TARGETED_ROLLBACK_PASS`; a separate catalog read found the endpoint absent and candidate unregistered.

The fixture used SQL claim simulation and did not delete price rows. Actual signed HTTP/JWT, a visible committed deployment, and Flutter screen acceptance remain pending. Verify pagination across incoming events and query performance at representative audit volume before rollout.
