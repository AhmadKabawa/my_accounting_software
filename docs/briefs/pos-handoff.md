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
