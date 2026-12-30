# PUR-04 — purchase return amount and refund contract (test-only)

Applied migration: `20261229040319`, test project `mgtkjmkaydqrugvhplci` only. Production not touched. SQL preflight, rollback restoration and post-apply integration passed. Signed HTTP/JWT verified: 53/53 including two overlapping return posting requests; see JWT matrix. Test implementation verified, Flutter handoff pending; owner reconciliation question remains.

## Monetary contract
- B-73 source subtotal = sum(round(invoice quantity × unit_cost,4) − item.discount); net header total = subtotal − header discount; tax is the existing line tax. Allocate header discount once, proportionally to net invoice lines; round at four decimals, assigning allocation residual to the last positive-net invoice line by ID. No tax-rate recomputation.
- Partial return line net = round(return quantity × allocated invoice net / original quantity,4); the final partial return for each invoice line consumes remaining rounded net against actual posted line net. Tax = round(original tax × cumulative returned quantity / invoice quantity,4) − round(original tax × prior returned quantity / invoice quantity,4). This is the proportional formula with the cumulative residual applied at completion; avoids repeating half-unit rounding. A prior legacy return whose net already over-consumed the source or an invoice header/items mismatch > 0.0001 is rejected with ERP22/PUR04_SOURCE_TOTAL_MISMATCH rather than silently rewriting history.
- `erp.pur04_return_lines` is the shared source for quote, return posting and supplier refund allocation validation. `save_purchase_return_draft` link uses quote total, and `post_purchase_return` compares exact settled sum for same currency, no tolerance. Persist line total_cost = net (excludes tax), unit_cost = round(net/qty,4), stock movement uses that same rounded unit; monetary ledger/journal uses exact line net, tax and total. Stock movement quantity × rounded unit may differ from exact net because of the existing four-decimal unit field; journal/ledger use exact net. Draft raw cost fields are unchanged until posting.
- Posting locks return then source invoice and scoped stock rows (ordered variant ID); another overlapping return with an already-posted refund pending return posting is blocked ERP18/PUR04_PAID_RETURN_PENDING. Confirmed independently by overlapping signed HTTP requests: one 200 and one 400/ERP22/PUR04_RETURN_QUANTITY_EXCEEDED; both candidates had sufficient stock and competing quantities on the same source invoice.
- Scoped stock sufficiency aggregates requested quantities by variant in the return warehouse and compares on-hand minus reserved. Boolean only; no general inventory-read permission needed.
- Reservation table `erp.purchase_return_refund_drafts` is internal, RLS enabled/no authenticated table grants. Only explicit new reservation RPC can identify a header before allocations. Existing linked/allocated IDs are reused; no heuristic matching of pre-94 orphan headers. Multiple active/refunded/reversed vouchers fail ERP18. Cancelled vouchers can be replaced; old cancelled mapping is replaced on next call. An active draft/posted/reversed reservation blocks header/line changes; trusted posting and refund link remain permitted.
- Refund cash allocation total must exactly equal quote (ERP22/PUR04_REFUND_AMOUNT_MISMATCH); invoice/return scope, party, branch, debt currency, direction and voucher identity verified. Reversals retain existing behavior. Scope failures ERP16; insufficient stock ERP04; incompatible link/duplicate ERP18. The existing check_refund_service branch remains compatible and creates no payment.

## RPCs and Flutter handoff
| RPC | Result and authorization | Flutter action |
|---|---|---|
| `purchase_return_quote(p_return_id bigint)` | Draft only. JSON return_id,currency_id,net,tax,total,lines[item_id,net,tax,total]. purchasing.return + costs.view + operate branch/warehouse | Use server totals for return editor and refund amount. Remove blanket item/header-discount block only after client integration tests. |
| `purchase_return_stock_available(p_return_id bigint)` | Boolean, purchasing.return + operate branch/warehouse, independent of inventory.view/costs.view | Replace missing-balance-read blocker with scoped RPC; recheck on posting server. |
| `get_or_create_purchase_return_refund_draft(p_return_id bigint)` | JSON return_id,payment_id,status; purchasing.return + costs.view + finance.payments + operate branch/warehouse. Atomic replay of incomplete voucher | Open returned payment ID, never make a second generic header; link only after posted; handle reversed/ambiguous or cancelled by explicit status. Existing client flow does not yet consume this RPC. |
| `purchase_return_totals(p_branch_id bigint default null)` | Posted rows only; currency_id,total,posted_count, purchasing.view OR purchasing.return, costs.view, readable branch scope | Use for list totals; do not sum paginated rows, don't combine currencies. |
| `post_purchase_return`, `save_purchase_return_draft`, `post_payment` | Existing signatures unchanged; return post and purchase-linked refund post now enforce costs.view, exact quote and scope | Update `test/features/purchasing/returns/return_repository_test.dart`, `test/features/finance/payments/supplier_refund_lookup_test.dart` etc. Add full/partial, cents, resume-no-allocation, ERP18/ERP16/ERP04 and quote consistency. |

**Owner decision:** Is there an authoritative identifier for old refund headers saved before their first allocation? No automatic association will be made without it. Historical invoice header/item discrepancy beyond 0.0001 or historic over-credit needs explicit reconciliation. No Flutter code changed.

## SQL evidence
Eight scenarios, both pre-apply transaction and post-apply transaction, real non-superadmin MANAGER under SQL authenticated claims:
| Scenario | Full return | Two partial returns sum |
|---|---:|---:|
| no discount | 131.7000 | 131.7000 |
| item only | 129.9197 | 129.9197 |
| header only | 128.5599 | 128.5599 |
| both plus tax | 138.5990 | 138.5990 |
Both-tax tests cover actual SQL payment posting, exact link/post, 0.0001 mismatch rejected, duplicate ERP18, recover same header without allocation, edit block incl. direct header/item DML, other-branch ERP16, costless quote/post denial, stock boolean without inventory permission, totals scope, excessive quantity. SQL claims are not signed HTTP. Fixtures rolled back.

Baseline MD5 locked for `post_purchase_return` 7777bf40158a789d0478f2941534d4fa, `save_purchase_return_draft` d54f2104737215f2cb46df957a9cedfb, `erp.post_payment_core` 3ba79e93a6cfa221b517d10c07f8af42, `erp.guard_purchase_draft_refund` 9e3e3b8e76d20667859cbe8f8c27b6df. Explicit rollback script dry-run restored all four and removed quote/map; subsequent transaction rolled back. Rollback refuses nonempty reservation table (reconciliation needed before rollback, not silent deletion). Migration notifies PostgREST schema reload. File and live normalized body hashes match all 14.

| Function | MD5 | SECURITY DEFINER | anon EXECUTE | authenticated EXECUTE |
|---|---|---|---|---|
| `erp.guard_purchase_draft_refund` | `e77aefbf28eb62951e956445a34c0284` | true | false | false |
| `erp.post_payment_core` | `a88f793c943b9de69a0baa8ba44e32b7` | true | false | false |
| `erp.pur04_guard_reserved_return` | `46f8f0348938e166501b3e351bb4b0d9` | false | false | false |
| `erp.pur04_refund_reserved` | `f791538add13fb433a7f9f6df313ef16` | true | false | true |
| `erp.pur04_return_lines` | `72a6f7a378b257d5524e1dea50249f00` | true | false | false |
| `erp.pur04_return_scope` | `3c74c134ef675bd1957a843b81a01840` | true | false | false |
| `erp.pur04_stock_ok` | `c25bb711d61f74e9ea4d0dc90945e390` | true | false | false |
| `erp.pur04_validate_refund_payment` | `7b80dd3e58ac85c63b6ad797f9e41426` | true | false | false |
| `public.get_or_create_purchase_return_refund_draft` | `cd55bd1caea66a22d1fe4fd6f149e92a` | true | false | true |
| `public.post_purchase_return` | `40fb23f6502be84778c8c96d84c1fa15` | true | false | true |
| `public.purchase_return_quote` | `9fd55e17634b0aecc2cfe46a489737fc` | true | false | true |
| `public.purchase_return_stock_available` | `87de12e4ca99926b2e474d96c3657ac5` | true | false | true |
| `public.purchase_return_totals` | `1e1987b40d57efaaca3a961b7a5effe1` | false | false | true |
| `public.save_purchase_return_draft` | `53fb1fc8b5ca1e70a95e9affac07edaa` | false | false | true |

## Signed JWT and cleanup evidence (2026-12-29)
Four disposable actual Auth users (MANAGER on branch 1, limited MANAGER on branch 2, purchase without costs.view, purchase without inventory.view+costs.view) logged in HTTP 200. 53/53 actual PostgREST calls passed; [matrix](../../JWT_MATRIX_2026-12-29.md). Both-discount+tax quote, actual refund posting, link and return posting all matched 37.6000. Allocation 37.5999 rejected ERP22; duplicate allocation against already posted return rejected ERP18. Simultaneous requests for two separate drafts (4 units each, 6 remain on original invoice, physical stock sufficient due to separate isolated invoice) overlapped 2.549s, exactly one returned 200, other 400 ERP22/PUR04_RETURN_QUANTITY_EXCEEDED. No artificial transaction claims in these HTTP tests.

PostgREST `Prefer: tx=rollback` probe did not roll back, so actual posting used separately tagged synthetic supplier, SKU and invoices, not shared invoice fixtures. The read-only/aborted shared-source draft probes never posted. Four sign-outs returned 204. [Scoped cleanup](tests/94_pur04_rest_cleanup.sql) dry-run first rolled back; then the exact synthetic fixture IDs were removed. Verify: both invoices 145/146, returns 48–52, payments 215–217, journals 645–649, variant 261 stock/balance, cash, supplier ledger, refund mappings, 34 actor audit entries and 4 auth/public users removed; eight temporarily disabled immutable-history guards restored. Shared posted invoice 3 remained total=40, stock variant 8/warehouse 2 remained 22.0000. No shared document postings or production writes.
