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

## Two database waiters, posting and reversal

A third, test-only SQL transaction locked the isolated target row for seven seconds, checked the blocking chain via pg_blocking_pids and released the lock by rolling back. Two separate authorized Auth sessions submitted HTTP requests during each hold. Each observation had two distinct waiting database sessions, chain depth two. The holding session changed no data. The normal PostgREST writers committed independently.

| Pair | HTTP overlap | First completed business action | Other request |
|---|---:|---|---|
| Bank to cash transfer posting | 9.875 s | 200 | 400 / ERP02 already posted |
| Reversal of that transfer | 10.280 s | 200 | 400 / ERP02 already reversed |
| Bank owner contribution posting | 9.490 s | 200 | 400 / ERP02 already posted |

Reversal replay requires reading the linked reversal after an uncertain result. The second call did not return the same success response.

## Purchasing and stock

- Saving a numbered purchase invoice returned 401/42501 anonymously and 400/ERP16 for both restricted actors. A bad second item produced 400/ERP22 and no header. Concurrent identical saves (3.205 s overlap) returned 200 and 409/23505 on ux_purchase_inv_supplier_number. Exactly one header matched. Competing posts (3.270 s) returned 200 and 400/ERP02. The [unnumbered failure](finance/FINANCE_REGISTERED_EVIDENCE.md) remains open.
- A stock adjustment saved before the invoice posted had a zero system quantity. After the committed purchase, posting that adjustment failed with 400/ERP22, message STOCK_CHANGED and a JSON variant_ids list identifying the changed item. A stale save failed with 400/ERP22 and STOCK_ADJUSTMENT_VERSION_CONFLICT.
- The purchase return save denied anonymous (401/42501) and restricted actors (400/ERP16). A transport sink discarded the authorized response without parsing status, ID or body. Another login used the retained request key and branch to recover exactly one draft. Concurrent replays (2.643 s overlap) and a changed-reason retry returned the same ID. Quote total 6, stock availability true. This exercises client-side response loss without inducing a network outage or running Flutter.
- In a second role configuration the scoped coworker gained branch A operation, costs.view and an assignment to the same test terminal, with sales.create and pos.session. The ordinary return read then yielded one row, creator recovery zero. Receipt reads yielded null for the transfer and ABSENT for the owner. The financial account was visible but the balance row was omitted. The assigned coworker without an open shift received ERP16 for favorites. This later configuration is distinct from the initial matrix.

## Additional completed signed checks and stopping boundary

- Another pair of purchase-return posts returned 200 and ERP02 (3.529 s client overlap). The successful return credited 6. The attempted extra lock hold did not observe database waiters, so this is not a measured database-blocking pass.
- A signed owner reversal succeeded after granting the synthetic actor payment.cancel. History with embedded reason, lines, account and currency yielded separate posted and reversed entries, one in each page.
- A second receipt test discarded the entire original transfer and owner voucher reply, recovered by request UUID from the second login and repeated the same save. Both retries matched their recovered responses. Neither required a new document.
- B-71 HTTP edits on seven existing posted child paths used an invalid null UUID so an absent business guard could not mutate production-like fixtures. Six paths returned ERP03: payment lines and allocations, purchase invoice items, sales return items, journal lines and received stock transfer items. Sales lines returned ERP22 from the POS draft guard instead. Readback was unchanged. Signed checks on isolated posted purchase-return and stock-adjustment items also returned ERP03. This proves eight explicit item-lock responses plus one prior POS guard response. It does not replace full signed business posting acceptance for the nine paths. The earlier attempts to change an identity column returned 428C9 at PostgreSQL's identity gate and are not business-guard evidence.
- B-47 signed full-save duplicate SKU and duplicate generated combination each returned HTTP 409/23505 on the expected constraint, leaving zero variants and unchanged revision. Corrected save returned two generated keys and nullable draft units.
- B-39 used two new synthetic PNG files, product and color. The no-role upload returned HTTP 400 with embedded 403 AccessDenied, authorized upload returned 200. No-role attachment returned ERP16, authorized attachment returned 200, and duplicate attachment returned ERP22. No file removal was attempted.
- The numbered invoice had one purchase journal, its full return one return journal. The isolated stock adjustment that initially failed was later posted after the returned stock restored its snapshot, then a second adjustment reset the isolated stock to zero. Both bank and cash accounts show zero net financial movement across the original transfer, its reversal, owner posting and reversal. Six financial movements, two cash drawer-linked moves, one transfer reversal, one payment reversal and zero nonzero stock balances in the isolated warehouse were confirmed by readback.
- The committed owner deactivation had no observed waiter and the interrupted posting request supplied no usable HTTP evidence. Later readback showed DRAFT, zero movements and zero journals. This does not close the inactive-owner race. The second interrupted test batch has no retained HTTP responses, so no additional assertions are credited.
- The original test shift closed successfully. Final readback at consolidation confirmed all three test users disabled with password hashes cleared, no open test shifts, latest ledger still 131. Synthetic test rows and uploaded files remain in the test project because deletion is outside scope.
