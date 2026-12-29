# POS cashier UX — Phase 1: backend and contracts (read-only)
2026-12-26 · base `34270b7f673eae9d99d6c4e5fafafcce3bdb1f92` · branch `fix/pos-cashier-ux`. No Dart changes, migration, fixture writes, or merge. Review gate before stage 2.

## Target and environment
- App boot: `lib/main.dart` → `AppConfig.ensureConfigured` → `EnvConfig.supabaseUrl` (compile-time SUPABASE_URL). `config/dart_defines.example.json` is a placeholder; real `config/dart_defines.json` is not tracked (404). Repository backend record names project `mgtkjmkaydqrugvhplci`; Supabase list_projects confirms active healthy **test vaude store with claude** at https://mgtkjmkaydqrugvhplci.supabase.co. This is the documented development target, not proof of the currently installed app's injected URL. Owner must confirm actual build URL, without sharing any key.
- Used Supabase metadata/read-only queries against that project. No active development branches (list_branches returned []). Two other accessible projects inactive, not selected or resumed. No local Flutter, Dart, PostgreSQL, psql, Docker or Supabase CLI; GitHub connector available; no authenticated local checkout. No disposable DB ready.
- Live pg_proc inspection: `public` has **0** pos_* functions; `erp` only `pos_session_assignment_guard()` and `pos_session_guard()`. Migration history does not contain 57. This verifies the owner's backend blocker, not an app runtime reproduction.

```sql
select n.nspname, p.proname, pg_get_function_identity_arguments(p.oid)
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where n.nspname in ('public','erp') and p.proname like 'pos\_%' escape '\'
order by 1,2,3;
```

## Contract comparison (static, against pending SQL)
[Migration 57](../backend/reference_migrations/57_pos_cashier.sql) and [fixtures](../backend/reference_migrations/57_pos_cashier_tests.sql) inspected with `lib/app/features/pos/data/pos_repository.dart`, `domain/pos_models.dart`, its controller and callers. Arguments below omit common `p_` prefix. JSON decimals are strings for precise Money/Decimal parsing. The RPC name/argument set and shape at call sites match the pending declarations; this is not PostgREST/JWT validation.

| RPC | Request keys | Response / consumer |
|---|---|---|
| pos_open_shift | uuid, terminal, opening [{currency_id, amount}] | object session_id,status; controller resolves session using REST |
| pos_opening_currencies | terminal | rows account_id,currency_id; shift open |
| pos_catalog_lookup | session,list,query,barcode,available,category,color,size,offset,product,invoice_currency | rows variant_id,product_id,product_name,sku,color_name,size_name,warehouse_id,available,unit_price,currency_id,image_url; PosVariant |
| pos_customer_search | session,query,offset | rows id,name,phone,default_price_list_id; picker |
| pos_customer_context | session,customer,currency | object id,name,balance,currency_id,credit_limit,credit_limit_currency_id,credit_used,invoice_to_limit_rate |
| pos_sale_policy | session | object discount_cap_percent,exceptional |
| pos_save_draft | session,uuid,header,items | sale snapshot object id,uuid,invoice_number,session_id,customer_id/name,price_list_id,currency_id,sale_date,due_date,updated_at,status,payment_status,subtotal,discount,tax,rounding_amount,total_amount,items |
| pos_read_draft | session,uuid | same snapshot |
| pos_refresh_draft_prices | session,uuid | object refresh,draft (snapshot) |
| pos_discard_draft | session,uuid | void |
| pos_held_drafts | session | rows uuid,invoice_number,updated_at,customer_name,piece_count,total_amount,currency_id,cashier |
| pos_payment_accounts | session | rows account_id,currency_id,account_name,account_type |
| pos_payment_preview | session,currency,tenders,change | object paid,tenders,change; preview does not return remaining or invoice total |
| pos_checkout | session,uuid,header,items,tenders,change,expected_total,accept_credit | sale snapshot + payment_id,paid,remaining,tenders,change (immutable response) |
| pos_checkout_status | uuid | receipt snapshot or object status=NOT_FOUND |
| pos_cash_currencies | session | rows account_id,currency_id |
| pos_shift_summary | session | object invoice_count,held_count,sales,tenders by currency/method |
| pos_expected_cash | session,counts [{currency_id,counted_amount}] | JSON array of account_id,currency_id,expected_amount,counted_amount,difference; caller uses rows parser |
| pos_close_shift | session,counts (reviewed rows + reason) | object session_id,status,counts |
| pos_reconciliations | branch | rows id,session_id,currency_id,count_date,expected_amount,counted_amount,difference_amount,status,reason,reversal_of_id |
| pos_reverse_reconciliation | id,reason | JSON object from reverse_cash_reconciliation |

Draft header: price_list_id, currency_id, customer_id, due_date, discount, optional expected_updated_at. Items: variant_id, warehouse_id, quantity, discount, optional unit_price (checked, never editable) and tax_rate_id. Snapshot line contains these plus id, product identity, SKU/colour/size, available, list_price/list_price_currency_id/price_exchange_rate, currency_id, tax_amount, total_price; no unit_cost or cogs_base. Tenders request {account_id,method,amount}; change {account_id,parent_index,amount} or null. Tender response adds currency_id,net_source,settled,book_rate,settlement_rate,source_rate_at,target_rate_at. Server paid is net settlement in invoice currency; display tendered native amounts separately, never add currencies. Keep exact same UUID and frozen request during recovery.

Live pg_proc confirms dependency signatures for get_allowed_price_lists(p_branch,p_terminal,p_customer), get_draft_price_warnings(p_sale_id), branch_stock_lookup(p_variant,p_current_branch), quick_add_customer(p_name,p_phone,p_whatsapp DEFAULT NULL), refresh_draft_line_prices(p_sale_id,p_line_ids DEFAULT NULL), resolve_price, resolve_price_detail, post_sale, post_payment, post_cash_reconciliation, reverse_cash_reconciliation, and the referenced ERP helpers including fx_operational_conversion and raise_err (fourth parameter defaults NULL). Legacy externally called RPCs above grant authenticated, not anon. `require_perm(array[...])` is **any-of**, not AND: payment preview/checkout make separate checks where required. Confirm actual roles/branch access with tests; metadata is not execution. pg_attribute confirms `pos_sessions.uuid`; a REST-equivalent SELECT of session columns LIMIT 0 returned [] without error.

## Contract gaps / owner decisions (not implemented)
| Issue | Actual evidence and recommended decision |
|---|---|
| P0 migration approval / environment | 57 contains BEGIN/COMMIT, creates functions, guards, private request table and drops/recreates reconciliation index; fixture installs a trigger and writes financial/stock records even though it rolls back. Authorize applying it **only to a nominated disposable DB/branch** with correct fixtures; do not run on live test vaude. No automatic branch creation/cost or deployment. |
| P1 independent filters | Lookup is capped 60/order p.name,v.id and color/size inputs are names, not IDs. Propose scoped facet endpoint independent of current search/filter/page with stable dimension identities, or existing independently queried reference sources if verified equivalent with same scope; existing master colour entity is not necessarily product_colors.name. No client page-derived options or unbounded fetch. Approve selector/contract before implementation. |
| P1 filter UI | screen_study_rules forbids AppChipSelect/AppDropdownMenu as list filters; clickable count cards require trusted server counts, and >5 values needs approval. Propose existing FilterBar.filterControls + CoreEntityPickerField.fromSource, active removable filters, AppSwitch available. Defer category chips unless explicit owner-approved design with count/selection contract. |
| P1 server tax | Sale snapshot returns tax/tax_amount, but catalog lookup omits tax_rate_id, and save computes tax only when item supplies it. Show only valid returned snapshot (not stale after edit). If tax is required on new items, backend must define assignment/source; don't guess tax or calculate in UI. |
| P1 receipt identity / print | Snapshot lacks store, branch, cashier display identity; session currently supplies terminal name/branch ID, access username, not immutable receipt identity. Agree authoritative identity projection and whether store means legal/company name or branch. Existing renderer has no roll kind and returns invalidSheetLayout when height resolves null. Propose measured single continuous receipt via shared preview/print, bounded height/pixel limits with explicit handling for very long receipts, no fixed 8-line pagination; additive Core change and tests. |
| P1 customer credit scope | pos_customer_context SECURITY DEFINER sums all party ledger rows, ignoring branch scope established in A-76; cross-branch total could expose data. Confirm whether explicitly authorized company-wide credit view is intended, or constrain display and limit policy separately. Do not silently use scoped balance as company-wide or change finance rules. |
| P1 blind count boundary | pos_expected_cash validates every currency before returning expected amounts. But pos_shift_summary is callable before counting and returns sales/tender totals; current UI hides those totals until review. Owner must confirm whether UI blind count is sufficient or server must withhold revealing totals until valid count. Preserve current locked close/review behavior. |
| P2 held order | pos_held_drafts returns all own DRAFT rows sorted updated_at DESC only; UUID is available as stable tie-break. Proposed contextual sorting of the complete authorized result (newest/oldest plus UUID); if independent/paged list or exact server sort/count required, extend the RPC and engine adapter before paging. No fake count or sum across currencies. |
| P2 Core layout and dialog guards | Current PosLayout places summary below entire width, considers mobile <600; ScreenEngine has 600/1200 class boundaries, no POS 900 token. Add POS-specific layout capability inside Core; verify real pane width. AppScanInput has own controller, onScan and no search callback. Add opt-in unified scan/search mode preserving existing consumers and HID, not a second independent field. AGENTS and screen standard require showTransactionDialog + EntityEditor for short operations, not raw AppFormDialog constructor; keep lifecycle/guard or request documented exception where incompatible. |
| P2 targets / quantities | AppComponentSize.posPay=64, mobile hitArea=44, large=48+; AppMenu uses hitArea. Use existing explicit size/token as possible; add safe opt-in POS touch size in Core if needed. SQL pos_number accepts up to four decimal places and >0 quantity; no integer-only assumption. |

Backend request log is already 797 lines (guidance limit <150; grandfathered baseline), so this report carries the decisions instead of extending that log. No existing core contract changed; add CORE_CHANGELOG entries in the actual independent Core commits.

## Test evidence and gaps
- Existing 57 fixture needs explicit settings pos.test.user/terminal/variant/list/customer/other_cashier, 2 cash currencies and open period/priced stock/credit customer. It verifies opening UUID duplicate and second open rejection, draft save/read/held, invalid draft rollback, anonymous unpaid rejection, forced late payment failure rollback, mixed-currency/change, checkout/status same UUID, altered UUID payload rejection, credit, other cashier denial, false expected/incomplete count and close difference ledger. Transaction rolls back; claims simulated, not signed REST/JWT.
- Not run: missing disposable target and migration approval. Grant loop does not assert all expected functions are present; add explicit existence check and execute catalog/search/filter/pagination, allowed lists, tax inclusive/exclusive, reprice/discard, reconciliation reverse, stale review, concurrent checkout/last stock and real authorization tests before declaring migration verified. Compare RLS/grants, invalid roles, actual REST JSON shapes/errors and triggers with deployed dependencies. Do not infer success from SQL text.
- Existing UX observations are static, **not** RED tests. Stage 2 will run a regression before each fix; if CI cannot start or a defect does not reproduce, report that and do not claim RED/GREEN. No screenshots taken in stage 1.

## Stage 2 regression matrix (planned)
| # | Evidence on base | Test before fix |
|---:|---|---|
| 1 | pos_widgets PosNotice reads mutable controller, payment/close errors call changed | modal emits notice and stays visible, no rebuild from unrelated event required |
| 2 | pos_workspace_page/pos_held hold; pos_payment customer/dueDate; pos_close reason | trigger each missing prerequisite, assert distinct localized guidance ar/en |
| 3 | pos_sale Escape → widget.onExit | no route departure; top overlay only, pending/dirty guards |
| 4 | page-level CallbackShortcuts | search/edit Delete and numpad +/- preserve basket; unfocused shortcuts still work |
| 5 | pos_sale _scan sets selected=last regardless of changed row | scan A/B/A; A selected, rejected scan leaves selection unchanged; queued scans ordered |
| 6 | pos_catalog options from products filtered page | colour+size choices remain independent after filtering and across pages; backend decision required |
| 7 | posAmountDialog/_quick/_reverse dispose outside dialog State | pop then pump exit animation, no disposed-controller exception; cancel and accept |
| 8 | pos_customer separate AppTextField search + PosPicker | exactly one search/picker surface; query, loading/error/retry, select, clear, quick add |
| 9 | pos_sale _qty → money amount dialog | decimal quantity semantics, localized input, no money formatting/currency, valid max stock |
| 10 | pos_receipt perPage=8 and heightMm=130 | 58/80mm preview/print with 1/8/9/100 lines/wrapping, identity and no fixed cut; Core/backend decision required |
| 11 | pos_held warnings, shift opening, payment/close/reconciliation, receipt raw values | localized date/method/status/FX label and variant identity or translated unavailable; never expose internal id substitute |

Preserve existing queue, encrypted user/session basket, exact request/UUID, PosCheckoutRecovery, server scope and no posting offline. UI review/reflow, screenshots, role/JWT, physical scanner/printer, Windows and actual phone remain pending. Stage 1 is **statically reviewed / live metadata verified, database execution blocked**; owner approval required before stage 2.


## Frontend contract implementation follow-up (2026-12-26)

This follow-up is frontend-only; it does not change or apply pending SQL.

- Decision A is recorded: hide uncounted expected amounts from the assigned cashier only; do not suppress authorized manager/accountant views. RLS enforcement and SQL fixes are owned separately.
- Repository boundaries now parse typed shift/session/opening/summary/count/close, payment-account/preview/plan/tender/change/remaining, held-draft and reconciliation responses.
- The close flow preserves `sales=null` and `tenders=null` before the first count. It reuses the same attempt UUID for an unchanged retry; a recount creates a new UUID with a reason.
- The payment dialog uses server draft total and preview total/remaining; checkout carries the exact canonical `plan` from preview. Client basket estimates are display-only and no client tax amount is sent.
- Checkout recovery status-checks before retry and resubmits the unchanged frozen request only on `NOT_FOUND`. Basket persistence and frozen request serialization are unchanged.
- Added focused contract tests for null pre-count totals, typed count/held/payment responses, server-only tax fields, ERP22/ERP24 mapping and checkout recovery including `NOT_FOUND`.

Not verified here: Flutter test execution/formatting, REST/JWT, live Supabase, migration/RLS behavior, physical scanner/printer, and CI. No database operation was performed.


### Open backend contract item — manager pre-count view

The UI cannot fulfill manager/accountant pre-count visibility from the present RPC set: `pos_shift_summary` returns null amount arrays before any count for all callers, and `pos_expected_cash` requires and persists a count attempt. No read-only manager expected-cash endpoint is declared. This is reported to backend; no client-side calculation or synthetic count is introduced.


- ERP24 handling now refreshes the saved draft and requires explicit old/new server-total confirmation before previewing again. ERP22 re-runs payment preview; updated FX and remaining amounts must be reviewed before checkout is attempted again.
