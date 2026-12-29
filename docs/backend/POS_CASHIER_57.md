# POS contract — migration 57 (pending, not deployed)
2026-12-26 · base 6661866e5. No schema writes performed on the connected Supabase project.

## Evidence and contracts
Read-only catalog inspection of the live target verified the columns, constraints, RLS policy predicates, trigger functions, and full `erp.post_payment_core` body. The migration is deliberately pending in `reference_migrations/57_pos_cashier.sql`; neither it nor its tests have been executed.

| RPC | Parameters and behavior |
|---|---|
| pos_opening_currencies | p_terminal bigint; assigned active terminal's eligible cash account/currency pairs, base first |
| pos_open_shift | p_uuid uuid, p_terminal bigint, p_opening array of currency_id, amount (decimal string); one open shift; retry identical UUID returns same session |
| pos_save_draft | p_session bigint, p_uuid uuid, p_header {price_list_id,currency_id,customer_id?,discount,due_date?,expected_updated_at?}, p_items array {variant_id,warehouse_id?,quantity,discount,tax_rate_id?,unit_price?}; atomic full replacement preserving unchanged server prices; header and items returned without cost |
| pos_catalog_lookup | Bounded variant search (barcode/name/SKU, category/color/size/available), authorized terminal warehouse and allowed list, no costs |
| pos_customer_search / pos_customer_context | Server-filtered customer search, native debt, advisory converted credit limit context; no cross-currency raw addition |
| pos_sale_policy | Discount cap and exceptional permission |
| pos_reconciliations | Manager/accounting permission, branch-scoped history for reversal |
| pos_held_drafts | Same-shift DRAFT invoices; cashier, customer, piece count, currency and total |
| pos_read_draft / pos_discard_draft | p_session, p_uuid; same user's open shift only; discard only DRAFT |
| pos_refresh_draft_prices | p_session,p_uuid; wraps deployed refresh_draft_line_prices; returns refresh summary and recalculated draft |
| pos_payment_accounts | p_session; account_id,currency_id,account_name,account_type limited to terminal cashbox and default bank account |
| pos_payment_preview | p_session,p_currency,p_tenders,p_change; server-calculated settlement plan incl. quote times and amount paid in invoice currency |
| pos_checkout | p_session,p_uuid,p_header,p_items,p_tenders,p_change,p_expected_total,p_accept_credit; atomic draft + posting + receipt + allocations; identical UUID/JSON retry returns committed snapshot |
| pos_checkout_status | p_uuid; same owner + operate branch, POSTED snapshot or NOT_FOUND; lookup before any uncertain retry |
| pos_cash_currencies | p_session; account/currency only; no expected value |
| pos_shift_summary | p_session; invoice_count, held_count, grouped sales and net tender method/currency arrays |
| pos_expected_cash | p_session,p_counts array of currency_id,counted_amount; every required count required; returns expected/count/difference per currency |
| pos_close_shift | p_session,p_counts with currency_id,counted_amount,expected_amount,reason; compare reviewed expected vs freshly locked calculation, post each, close in one transaction |
| pos_reverse_reconciliation | p_id,p_reason; existing reverse_cash_reconciliation permission checks and accounting behavior; requires reason |

All new exposed RPCs explicitly grant EXECUTE only to authenticated; private helpers and private checkout-request table unavailable to app roles. Search path empty. All amounts in RPC snapshots are strings to retain numeric precision. Caller derives list from get_allowed_price_lists and uses server-returned totals; no client-supplied cost, tax amount, posting status, account currency, branch, dates of posting, or journal data. Tax rate ID must be an active actual rate if provided; no product-to-tax-rate relation exists in inspected catalog.

## Payment and cash semantics
- Deployed payment type CUSTOMER_RECEIPT, context SALE_RECEIPT, input line PAYMENT / IN, change CHANGE_GIVEN / OUT with parent cash line, allocation DEBT tied to incoming line, exactly one sale. Payment core validates accounting rates, cross-currency settlement and source/settled amounts. No cash tender or outstanding balance on anonymous unpaid sale.
- Operational RECEIPT conversion is used for invoice settlement; accounting cash movement uses approved book multiplier. Cross-currency change reduces original cash parent's source allocation by book-equivalent rounded to stored precision. If incompatible rounding/FX or remaining debt occurs, the transaction refuses rather than guessing; verify with real approved BUY/SELL/BOOK quotes. No card change.
- Only account types CASH and BANK exist. Cash belongs to terminal's active cashbox/currency; bank must be terminal's configured default active bank account. Card, bank transfer and wallet are methods against that configured bank account; there is no separate wallet/device mapping.
- Expected cash uses opening cash plus signed session/account financial transactions, including expenses and prior posted/reversed differences, excluding the current recon's own generated movement when verifying post. Multiple cashboxes or missing currency accounts block close instead of hiding money.
- The previous unique recon index excluded only CANCELLED, making a reversal/new count impossible. Replacement permits one active original (DRAFT/POSTED), retains reversed audit rows, and allows one reversal per original (existing separate unique index).
- POS status posting now requires checkout and direct authenticated POS draft DML is blocked; use POS save/discard/refresh RPCs. Existing non-POS document operations and posting core remain unchanged. Opening cash and shift identity are immutable; POS close must use atomic close.
- Owner must review compatibility with external integrations that used direct POS DML or old post_sale/refresh_draft_line_prices for POS. Migration 57 is intentionally a coordinated API change for POS (not inventory).
- Drafts are same-shift only. Warning before close with held invoices is required; owner must establish operational procedure to discard or resume prior to close. No automatic transfer of a draft to another cashier.

## Apply (owner only)
1. Merge no UI until the backend contract is approved and verified. Confirm migration 56 and 57 ordering, snapshot schema/permissions/index definitions, open periods, accounts, approved FX and a recoverable backup. No live database change during development.
2. On isolated disposable test DB matching current production schema, apply 57 in its transaction. Run self-contained rollback-only `57_pos_cashier_tests.sql` after supplying the explicit fixture settings. No test fixture is auto-selected from production.
3. Exercise real authenticated REST/JWT roles: assigned cashiers, another cashier, manager on correct/wrong branch, no permission, anon. Confirm unauthorized function/table calls, old direct DML failures, error codes, concurrent checkout on last stock, same UUID timeout, different UUID, concurrent posting and closing, cash discrepancy tamper, reversal before and after close.
4. Reconcile journals (debits=credits), sale/payment allocation sums, stock and party ledger before/after, per-currency actual cash including opening and expenses, both FX directions and rounding. Test cross-currency change in an independent fixture with non-identical operational/book quotes.
5. Owner approves controlled deployment; run advisors, enable feature only after confirmed RPCs, smoke-test cashier flow. Rollback `57_pos_cashier_rollback.sql` restores old functions/guards/index and retains committed request records. If reconciliation reversals/new counts have created history incompatible with the old index, rollback refuses; use a forward fix rather than delete accounting history.


## Frontend alignment checkpoint — 2026-12-26

Frontend contract is aligned to the pending SQL as the source of truth. This change does not apply, edit, or validate SQL and does not connect to Supabase.

- Decision A: blind expected amounts apply to the cashier assigned to the uncounted open shift only. A manager/accountant who is not that cashier retains authorized financial visibility. The SQL implementation is owned by the backend repair task; this frontend branch only reflects the approved behavior and must not be treated as proof of RLS enforcement.
- Shift summary preserves `sales=null` and `tenders=null` while `count_recorded=false`; the UI reveals aggregates only after a durable count review.
- Count review passes a stable attempt UUID and optional recount reason. Retrying unchanged counts reuses the same UUID; a recount uses a new UUID and requires a reason. Close sends account/currency, counted/expected amounts and reason from the reviewed server result.
- Payment preview is bound to the saved draft UUID and consumes server `total`, `remaining`, and canonical `plan`. Checkout forwards the exact preview plan and server total without client recalculation. `pos_remaining_tender` is parsed as a typed result; its `settled` field is decimal text.
- Tender method values are limited to SQL-backed `CASH`, `CARD`, `BANK_TRANSFER`, and `E_WALLET`.
- Checkout recovery checks status before retry and reuses the unchanged frozen request and UUID. `NOT_FOUND` permits resubmitting that exact request; a posted receipt prevents another submit.
- Basket persistence and frozen checkout request JSON formats are unchanged. Client line/basket estimates remain display-only; tax and authoritative totals come from saved server draft/preview responses.
- Shift, count, payment, held-draft and reconciliation response projections now have typed Dart models at the repository boundary.

Verification boundary: these are source-level frontend changes only. No Supabase call, migration, RLS test, REST/JWT integration, Flutter test execution or CI run was performed in this task.


### Backend contract gap — manager blind-count visibility

The frontend contract says only the assigned cashier is blind before counting, while a manager/accountant who is not that cashier can see expected amounts. The pending SQL's `pos_shift_summary` returns `sales=null` and `tenders=null` for every caller until a count attempt exists, and `pos_expected_cash` both records an attempt and requires counted amounts. There is no read-only, role-aware pre-count expected-cash/summary RPC in the declared contract. The frontend cannot safely fabricate a count or derive the expected amount from partial ledger data. Backend must provide a role-aware read-only projection (or amend the existing RPC contract); until then the close UI remains blind for all users. This is an explicit unresolved contract item, not a frontend workaround.


- Stale checkout quote handling: ERP24 refreshes the saved server draft, shows the old/new server totals and requires cashier confirmation before a new payment preview. ERP22 triggers a fresh server payment preview; the cashier must review the updated tender rates/remaining amount before confirming again.


### Backend contract gap — tax-rate assignment

The catalog lookup response does not include `tax_rate_id`, while the draft item contract accepts it optionally and draft tax is only applied when that ID is supplied. The frontend does not infer a tax rate or calculate tax. Backend must identify the authoritative tax-rate assignment source for each variant/branch before tax-inclusive sale acceptance can be claimed complete.

## Final cashier contract — migration 58 (approved 2026-12-27)

Owner's final backend/frontend instructions supersede the historic staging, backup and isolated-only gates above for the nominated experimental database. Migration 57 remains the authoritative base and is applied literally, then migration 58 additively. No changes to frozen checkout request or basket UUID.

| RPC (typed arguments) | Result |
|---|---|
| pos_catalog_products(p_terminal bigint,p_price_list bigint,p_currency bigint,p_query text,p_category bigint,p_only_available boolean,p_sort text,p_limit integer,p_offset integer) | one row per product: product_id,name,category_id,image,price_min,price_max,available,variant_count,single_variant_id,matched_variant_id |
| pos_product_variants(p_terminal bigint,p_price_list bigint,p_currency bigint,p_product bigint) | variant_id,color,size,barcode,price,available,image |
| pos_catalog_categories(p_terminal bigint) | category_id,name,product_count,sold_30d |
| pos_shift_balances(p_session bigint) | JSON object session_id,as_of,lines: currency_id,currency_code,payment_method,account_id,opening,receipts,payouts,change_given,expected |

- Catalog follows the active, assigned terminal, allowed list, branch stock and configured invoice currency; exact barcode match only supplies matched_variant_id, unambiguous single eligible variant supplies single_variant_id. Decimal quantities/prices are text; missing price is null; IDs/counts integer. Search filters product before pagination; NAME sorts name/id, BEST_SELLING sorts posted branch sales over 30 days then name/id. Availability is native summed variant stock, not reserved. Images may be null. Existing authorized variant lookup remains available to resolve warehouse and full sale-line data; no guessed warehouse.
- Shift balances is a read-only projection of independent currency/account/method groups, opening and movement amounts as decimal text; only manager (`pos.manage`) or accountant (`accounting.post`) with branch access, never the shift's own cashier even with both permissions. Cash expected is opening + signed receipts/payouts/change; no aggregation across currencies. No count attempt is created. Existing blind-count rules remain.
- Customer context continues company-wide per-currency ledger aggregates; add native configured credit-limit information alongside each currency row (null where no limit is configured in that currency), preserve legacy advisory booked FX fields; no individual debt entries. Never sum native currencies. Customer-free outstanding is disallowed.
- Receipt snapshots add `trade_name` (nullable authoritative company commercial name), existing `branch_name` independently; no invented company name. Preserve previously committed snapshots and checkout idempotency.
- Missing POS RPC error PGRST202 maps to the frontend's existing `PosKeys.serviceNotActivated` translation (only POS RPCs, not ordinary 404); frontend owns translations. Data/domain accessors are typed and additive; existing callers remain compatible.
- 58 rollback must retain posted transactions and receipt history, and must not drop a populated company-name field. Verify in rollback transaction before deployment; test real authenticated claims per role without exposing identifiers or secrets.

### Migration 58 implementation choices

- Product counts include every active variant of a published product, even if a particular variant has zero available quantity or no price. Availability is the sum of non-negative on-hand minus reserved quantities. The available-only filter excludes whole products with zero availability; the variant matrix retains unavailable cells. Exact barcode matches are only returned if unique within that product. Sale ranking and category sales count posted item quantities from this terminal's branch; no cross-branch sales are exposed. A missing image or price remains null.
- Shift balances classify cash movements as CASH, and bank movements by their authoritative payment-line method. Unclassified non-payment bank movements use OTHER rather than a guessed tender method. Banking lines have zero opening; the opening entries are cash only. The original pos_shift_summary stays backward-compatible; managers/accountants use the new RPC for live balances. Existing blind financial policies now hide uncounted amounts from the cashier of that shift only.
- Use the existing company-wide settings key/value store: GLOBAL / COMPANY_TRADE_NAME, nullable by absence or blank. No invented name, no change to receipt history, and no new redundant company settings table/column. A new receipt snapshot includes trade_name and branch_name separately.
- Customer credit_limit is native configured decimal text even when an advisory FX quote is unavailable; each currency row has its own nullable credit_limit. Invoice and credit-limit currencies have rows even at zero balance. Existing advisory FX fields remain nullable and only informational.

### Migration 59 — catalog visibility clarification

- Return **every active category** for the assigned open terminal, including categories with no published active variants. `product_count` and `sold_30d` are zero for an empty category; sold quantities remain limited to eligible products and posted branch sales over 30 days. No draft product or stock is disclosed, no signature changes.
- Product eligibility remains published with active variants. The UI starts without the stock-only filter (unavailable items cannot be added); the cashier can enable it explicitly. An empty filtered catalog explains how to clear filters. Do not silently publish existing drafts or fabricate stock to make the catalog appear populated.
