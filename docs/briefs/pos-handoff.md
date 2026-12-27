# POS final frontend — Screen Design Brief / handoff

Base: 235eb2055. Branch: fix/pos-final-frontend; target: merge/finance-inventory-pos.
Owner's final prompt supersedes the previous visual, backup and isolated environment gates.

## Screen design
- /pos: shift opening is a scoped operational form; own session first, terminal, opening amounts by currency; fixed submit. Existing PosLayout and Core fields/buttons. No generic CRUD or duplicate.
- /pos/sale: composite document, registered PosLayout. Header terminal/cashier/elapsed/network/held and menu; start basket tabs/customer/lines/total/discount/hold/pay; catalog in remaining pane or bottom sheet below 900. No bulk actions or generic CRUD. Use Money and server snapshots; local estimate labelled approximate.
- Catalog: one card per product, name/barcode query, category counts/order, available and bestselling filters, local per-user favorites and view preferences. Variant selection matrix uses unavailable state; never infer inventory or price. Paging, retry, loading, empty separately. Core buttons, scan input, cards, spacing, size tokens.
- Payment: short scoped transaction, multi-currency/method, native amounts, fixed confirmation, cash-only single change currency; no denominations; remaining-amount server call; no credit for cash customer. Preserve server preview and frozen request.
- Close: two dependent steps (blind count then server difference and confirm), not editable history; managers/accountants can read live balances in permitted branch; cashier cannot. Receipt immutable posted snapshot with trade name and branch; use shared print.
- Access: existing permission gates, server authority, branch scope; quick add parties.quick_add. No returns, old debt payment, cash withdrawals/deposits, customer display, or offline posting.
- Error/load/empty: use existing PosNotice/empty state/loading; distinguish PGRST202 from ordinary not-found; no fabricated runtime data.
- Accessibility: RTL/LTR, text scale, narrow/desktop, no fixed color outside Core. UI UX Pro Max consulted for responsive constraints, contrast, focus and touch targets.

## Backend handoff (backend-owned files)
Contract is exactly the four RPC signatures and projection fields in the owner's prompt; do not change them in frontend. Please expose typed models/repository methods and document them in docs/backend/POS_CASHIER_57.md before any contract change. The legacy PosVariant still requires warehouse_id, currency_id, product_name and unit_price to construct a sale line; the new variant RPC projection omits those. Please supply the authoritative conversion to a valid existing PosVariant (without frontend inventing warehouse/price), or retain the legacy lookup for this operation. Also provide company-wide per-currency customer balance/credit fields, receipt immutable trade_name/branch labels, and typed PGRST202 mapping. Please record the exact branch role permission for live balances (manager/accountant, cashier denied). No backend-owned files edited here.

## Verification
No local Flutter/Dart or app preview. GitHub connector push + Actions; screenshots generated only from widget tests with project fonts; no persistent data writes. Initial read-only Supabase pg_proc query against mgtkjmkaydqrugvhplci returned zero of the four new RPCs. Recheck after backend branch is pushed/deployed. Do not claim acceptance before CI and query evidence.

## Backend delivery — 2026-12-27

- Backend branch b15ec794eefa applied 57 literally and 58 after rollback-only tests. Supabase query: 27 public POS RPCs (23+4); all four new RPCs are authenticated-only. CASHIER, MANAGER, ACCOUNTANT and branch/no-shift denials verified with SET LOCAL ROLE authenticated. Original full 57 suite passed. No change to existing financial balances or posted records. TEST bank account zero; TEST matrix four variants, no stock. Turn off available-only to view it.
- Existing authorized `pos_catalog_lookup` remains the authoritative source of warehouse and full sale-line information, exactly as frontend variant selection already uses. New typed accessors in `pos_final_models.dart` and repository remain additive. Raw frontend calls are valid. Receipt `trade_name` is nullable GLOBAL / COMPANY_TRADE_NAME, branch_name separate. Customer balance rows have nullable native credit_limit; top-level fields retained. POS PGRST202 uses your translation key. No frozen UUID / basket schema changes from backend.
- Targeted backend CI [52144013660](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52144013660) passed; comprehensive evidence in [backend verification](../backend/POS_FINAL_BACKEND_VERIFICATION.md). Actual external REST, physical device, real company-name setting, tax-rate assignment and bank-card checkout not tested. Re-run combined CI and verify artifacts before accepting; no production PR merge.


## Follow-up — catalog visibility, currency and documentation guards

- Fixed documentation-consistency tests to treat `.agents/skills` as canonical and check the legacy `.claude/skills` pointer-only aliases, upstream licenses, canonical targets and AGENTS references. No guard or CI gate disabled.
- Backend 59 applied to nominated test Supabase, with rollback-only authenticated-role tests; all active categories are now returned, including zero-count categories. Owner approved publication of eligible drafts; no inventory or accounting records changed. Cashier-role read-only catalog verification passed in both active tender currencies and both allowed price lists. Authenticated application REST catalog/category requests returned HTTP 200 in the API logs. No identifiers, secrets, or row data are checked into the repository.
- Cashier defaults to all published products, retains the optional in-stock filter and offers reset/retry on empty states. Separate visible price-list and invoice-currency selectors share one cart-header row. Currency change uses server prices, clears stale barcode/undo entries and refreshes customer context; existing carts show confirmation before repricing. The choice carries into a new sale/tab and persists with the active basket. A new shift still uses the configured default price list currency.
- Tender account ordering prefers invoice-currency cash, then invoice-currency bank, then other currencies. Initial amount is prefilled only in the invoice currency; switching tender currency clears the old nominal amount. Cross-currency amounts and change remain server-quoted. No changes to frozen request or existing basket UUID.
- Widget regressions cover stock-only filter, empty category recovery, visible currency selector, currency-specific catalog request, next-sale inheritance and tender priority. CI and screenshots remain the release verification boundary; no local application or physical payment device tested, and no new sale is posted for this verification. Keep the PR unmerged.
