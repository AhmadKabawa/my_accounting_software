# POS cashier — Screen Design Brief (Phase C)
Date: 2026-12-26 · redesign base `34270b7f673eae9d99d6c4e5fafafcce3bdb1f92` · `fix/pos-cashier-ux` (from `merge/finance-inventory-pos`) · Web first; migration 57 pending; target execution explicitly permitted by owner subject to SQL review and verification. [Phase 1 contract review](pos-cashier-ux-phase1.md).
Scope: POS-01/02/03/04/05/07/09; S14–20, S64, S66/67, S80 receipt only. No returns, sale history, transfers, offline checkout, loyalty or terminal administration.

## Work study (touch/keyboard/HID)
A standing cashier handles merchandise and cash while watching a queue. Optimize scan → pay → confirm → new sale; keep totals and contextual nonblocking errors visible. Steps count deliberate actions, not server calls.
| Task | Steps | Preferred path |
|---|---:|---|
| Open shift (one currency) | 2 | enter opening count → open (default assigned terminal) |
| Sell scanned piece | 1 | HID scan; same variant increments |
| Search damaged barcode | 3 | F2 → type SKU/name → select variant |
| Change quantity/size | 1–3 | +/- or select line → size/color matrix → choose |
| Remove mistaken piece | 1 | Delete or remove; undo available |
| Hold and recover | 3 | F9 → held → resume (price review when needed) |
| Exact cash | 3 | F8 → Enter → Enter for new sale |
| Close one-currency shift | 3–4 | enter count → review → reason if nonzero → confirm |

## Navigation, type and data
| Screen / type | Source / fields | Access/action |
|---|---|---|
| /pos POS-01 short operation | assigned terminal + opening currencies; pos_sessions, pos_session_balances | pos.session + operate branch; own active shift |
| /pos/sale POS-02 composite document (T7) | catalog/barcode/stock; session, sale + line draft; allowed price lists, resolve_price_detail; customer, tax/rounding | sales.create; discounts sales.discount; exceptional only with discount.exceptional |
| POS-03 composite transaction | selected terminal financial accounts; approved operational FX; debt balance and due date | sales.post + finance.payments; own open shift; credit requires customer |
| POS-04 detail | server receipt projection with saved amounts (no costs) | own authorized sale; print/share no mutation |
| POS-05 scoped CRUD list of drafts (currently contextual dialog; independent index uses engine) | same session DRAFT sales, customer, lines, count, age and total; warnings / refresh | sales.create; resume/delete draft only |
| POS-07 wizard | server session count, totals per method/currency, blind counts and discrepancies | reconcile.cash + pos.session or pos.manage within branch; reverse accounting.post or reconcile.cash+pos.manage |
| POS-09 contextual read-only list | branch_stock_lookup(variant, current branch); branch, warehouse, on-hand/available | inventory.view_other_branches; no sale/transfer |
Sidebar entry POS-01 only; POS workspace top-level outside main shell, explicit exit returns safely to home or /pos. Direct /pos/sale validates session; no session goes to /pos. Child actions return to same basket; browser refresh restores user/session-scoped basket; logout never exposes another user's basket.

## Layout wireframes (logical start/end, mirror RTL)
Cashier workspace uses actual available width, logically mirrored in RTL; no whole-page scroll. Preserve the approved dedicated POS composite workspace and use its existing Core `PosLayout` (additive change only, separately logged). Its current mobile decision is <600 and its summary spans both panes; neither satisfies this redesign. Reuse ScreenEngine and add a POS-specific 900 threshold within Core, not a feature breakpoint. Keep controls ≥48dp and pay ≥64dp (existing `posPay` token); normal mobile hitArea is 44dp, so verify explicit POS control sizes and add an additive token/size option only if required.

```text
Wide >=900: [Exit · terminal · cashier · elapsed · connection · Held(n) · menu]
  start ~40%                     | end ~60%
  customer / price list / currency| unified scan/search F2
  cart lines (scroll)            | categories / available / filters
  estimated TOTAL (+ server tax) | product tiles (scroll)
  discount / hold / menu         |
  [PAY F8] (fixed in cart)        |
Narrow <900: [short session header] [scan + Catalog sheet]
  [cart lines scroll] [estimated TOTAL / actions / PAY fixed]
```

| Screen | ≥900 available width | <900 available width |
|---|---|---|
| Open | centered bounded card: terminal / currency counts / Open | same stacked card, bounded scroll and fixed action |
| Sale | cart 40% / catalog 60%, independent scroll regions; totals inside cart | scanner, scrollable cart, pinned total + pay; catalog bottom sheet |
| Payment | segmented method buttons + stable keypad / required, paid, remaining, change | stack methods/entry and summary, guarded fixed confirmation |
| Receipt | receipt preview + prominent change, print and new sale | preview scrolls, prominent change and fixed new sale |
| Held | search + newest/oldest and cards; scoped DRAFT only | search, order and scrolling cards |
| Close | step 1 blind count; step 2 reviewed differences/reasons/confirm | same ordered steps, fixed footer, scroll for counts/reasons |
| Other branches | variant heading / branch, warehouse, available / close | read-only cards / close |

One line: identity + variant details, line total, − / quantity / +; line menu variant/discount/other branches/delete under actual permissions. Global menu: reprice, confirmed clear, sound, guarded close shift. Undo only after deletion. No duplicate checkout entry point. Exit only explicit; Escape closes top overlay only; no basket mutation while EditableText has focus; F2/F8 and Enter continue to work with scanner flow.

Alternative rejected: catalog-first with scrolling total (slow glance and more taps); cart-first trade-off is catalog sheet on phone.
Blind count approved by task: expected and amounts that reveal it withheld before all counts are entered; then reveal differences, require reason, confirm. If ledger changes after preview, require fresh review.

## Capabilities / implementation constraints
- Search yes: barcode exact, name/SKU server search; available-only default. Stable variant id; bounded/paged results; filter before page, explicit error/no match, not fabricated inventory. Categories/colour/size use independent sources, never choices from the filtered page. Proposed category/colour/size via existing FilterBar.filterControls and CoreEntityPickerField.fromSource, activeFilters removal, AppSwitch for available. Category chip row deferred until owner approval (AppChipSelect/AppDropdownMenu not approved as filters; category count unknown). Current SQL filters colour/size by name, so first agree stable IDs or explicitly preserve name contract; no invented RPC. Catalog browse and matrix only when real variant rows exist.
- Held yes: cards, search customer/number, age/time, newest/oldest stable by UUID (server currently returns only updated_at DESC, no tie-break parameter), server count and grouped currency totals if available; resume/refresh/delete with confirmation. No stock reservation. CrudListScreen + Card renderer for independent list; contextual list remains part of workspace, not a new route; do not add a flat engine exception without owner review. No duplicate, add, bulk, export, active toggle or generic edit of posted sale. POS-09 read-only scoped contextual section, no mutation.
- Composite documents: header, lines, sticky totals, guarded lifecycle; no page-level scrolling; no arbitrary new entity editor. Existing PosLayout is the dedicated workspace; existing screen registry and typed composite-document exception cover it. Use AppScanInput/ScanService, AppButton(icon)/AppIconButton/AppMenu, AppCard/AppBadge/AppImage.network, AppEmptyState/AppSkeleton/AppLoadingIndicator/AppDivider, Money/AmountFormatter/AppMoneyDisplayBatch/AppBatchedMoneyText, AppDatePickerField and CoreEntityPickerField.fromSource. AppScanInput currently owns a controller and only exposes onScan; unified search needs an additive search/submit contract, never send free-text as an exact barcode silently. Quantity entry is a decimal quantity control, not AppMoneyInput; preserve fractional quantities allowed by SQL. Use the existing BigNumberInput as a feature keypad, without new packages. Use showTransactionDialog + EntityEditor for short operations, not a direct AppFormDialog constructor bypass; WizardScaffold for close step state where feasible. Any POS workflow exception needs explicit approval and registry record.
- Default terminal assigned/default then stable eligible; base currency first, explicit count (zero valid); party never preselected except explicit context; suggested price list if allowed. Payment accounts constrained to terminal cashbox/default bank, no arbitrary account guessing.
- HID: sequential queue with charset normalization before lookup; cache keyed by session/warehouse/list/currency and invalidated on context/reprice/checkout; focus restoration except active editor/modal; success/error text plus flash/sound toggle. F2/F4/F6/F8/F9, +/-, Delete, Enter/Esc with visible touch equivalents since browser intercepts keys.
- Quantity is editable; price is not. Selected row tracked by changed variant identity, not last index; failed scans don't change selection. Money/quantity parsing stay in domain/controller. Dialog-local controllers disposed by owning State after route teardown. Notices depend on reactive state in every overlay; use distinct actionable ar/en keys for hold/customer/due date/reconciliation reasons. ERP24/25/26/19, insufficient stock ERP04, warehouse ERP11, permissions ERP16, shift ERP22 and ERP12 mapped via existing localized error system. No cost projection. Discount amount/percent stored as amount; server caps and price validation authoritative.
- Cash, card, bank transfer, wallet only when authorized account mapping exists. FX from operational conversion, not invented cross rates; separate transaction/book and settlement rates per existing payment core. Net change only against CASH; explicit currency and rounding. Do not equate different currencies. Partial only with selected customer/due date and explicit confirmation; credit limit warning nonblocking.
- Pending migration 57 atomic save, checkout, server expected/close; retry UUID stable and status lookup before retry, changed payload forbidden for completed UUID. Keep basket through errors/refresh; no offline completion. Busy guard; clear only after verified server success. Reject unknown or unapproved finance/account mapping.
- Opening/closing and draft scope: no assumed access; backend derives branch/terminal/cash account from session. Separate SQL tests and rollback. Never apply without approval.
- Local storage: minimize payload to draft IDs, quantities and amounts under user/session isolation; no credentials; prevent cross-user restore. Connectivity banner; stale data marked; server errors preserve entry.
- Localize enum AppKey ar/en + registry; RTL visual layout follows core; native number input accepts Arabic/English digits, bidi-isolated money, semantic text + color, tabular numbers. AA light/dark; ≥48dp targets, ≥64dp pay; keyboard focus visible, restore scan on modal dismissal.
- Printing: shared PrintDocumentService.preview/print, immutable receipt snapshot 80/58 widths; no fixed 8-line/130mm chunks. Current PrintTemplateKind has only label/priceTag/sheet and renderer rejects unresolved height: proposed additive measured continuous-roll template/layout within Core, preserving bounded pages for other consumers, tested with long/wrapped Arabic text and height/pixel limits; owner review before Core change. Require authoritative store/branch/cashier identity at posting, not invented text or current-session fallback for old receipts. Retry print does not retry sale; copy/share when platform supports, fallback PDF.
- States: separate loading, confirmed empty/no results, denied (not empty), failed with retry (catalog, customer, held), busy with mutation controls disabled, stale/offline blocking checkout, success receipt. Pay disabled reason localized and visible (empty, offline, no permission, busy/uncertain); never hide blocked reason. Tax is server snapshot only (`tax` / `tax_amount`), unavailable or stale when basket changes; no client tax calculation. Payment preview auto recalculates valid inputs; retry only after failure; keep tender input on error and do not alter frozen request. No arbitrary zero when missing data; no fake controls.

## Verification & decisions
Stage gates: (1) backend/contracts & Brief; (2) all eleven defects, each verified RED before fix then GREEN or report non-reproduction, no speculative fixes; (3) formatter + responsibility split (every touched POS file ≤300 lines, no moving to evade guard), typed session/payment/held models preserving serialized basket/request; (4) sale layout; (5) payment/open/close/receipt. Pause after each for owner review. No merge. Owner approved target `mgtkjmkaydqrugvhplci` for verified SQL/schema/RLS changes; no paid resources, no merge. Use rollback tests before any persistent deployment. No fake server.
Current executor: no local checkout, flutter, dart, psql, postgres, Docker or Supabase CLI; connector reads/commits and CI possible. Local runtime, screenshots and widget regression failures are unverified; do not mark static inspection as RED. See phase 1 report for live read-only evidence and decisions.
Manual/CI targets: 360/600/900/1200/1920, RTL/LTR, light/dark, keyboard-only, text scaling; 1366×768 ≥5 cart rows + pinned total/pay without whole-page scrolling. Scan → F8 → Enter exact cash; verify focus in text fields, Escape, queue 100 items, disabled pay reasons, error/retry, 2 currency cash and change, tax snapshot invalidation, changed price, partial/credit, network timeout same UUID, persisted encrypted basket, held newest/oldest deterministic tie-break, blind count and concurrent close, 58/80 roll. Before/after captured only on real runnable build. Real scanner/printer and full REST/JWT fixture acceptance still require safe test data/owner test.
Prohibited/out of scope: returns, sales history, offline checkout, loyalty, transfer workflow, terminal administration, new packages without reason. Do not use an existing open shift for a write fixture or deploy while contractual/runtime tests are blocked. No design substitutions or unapproved scope expansion.

## Owner decisions and revised pending server contract (2026-12-26)
- FilterBar + CoreEntityPickerField approved; search and available-only always visible, category at most two interactions, active filters visible, restore scan focus. Independent `pos_catalog_facets(p_session,p_list)` returns colors, sizes, category IDs independently of search/page/selection; no new Core chip.
- Company-wide customer context returns native `balances[{currency_id,balance}]` and approved book-FX limit comparison, no cross-branch individual entries, no multi-currency sum without rate. Unavailable credit conversion is null, not zero.
- Preview takes authoritative saved draft UUID `p_uuid`; returns total, remaining, tenders and canonical `plan`. Checkout requires exact `p_expected_plan` and total, includes both in frozen same-UUID idempotent payload. Old callers deliberately fail until adapted. On rejection refresh preview and explicitly reconfirm; uncertain outcome still status first. `pos_remaining_tender(p_session,p_uuid,p_tenders,p_account,p_method)` quotes an exact native amount using server settlement and rounding; excludes edited tender from p_tenders; no fabricated rate/precision.
- Every tender shows native currency amount, approved settlement rate direction, equivalent invoice amount and updated remaining. Methods CASH/CARD/BANK_TRANSFER/E_WALLET only under actual account links. One cash-only change record may be a different currency than its cash parent; insufficient cash/overpayment rejected; split change not approved for implementation. Quick denomination configuration missing in schema; confirm source before adding settings/columns.
- Blind count: `pos_expected_cash(p_session,p_counts,p_attempt,p_recount_reason)` persists private append-only attempt before returning differences; same UUID/input retry returns recorded result, new count requires reason. `pos_close_shift(p_session,p_counts,p_attempt)` locks, requires latest actor's attempt, exact count review and current expected amounts; no update/deletion via API. Pre-count summary hides amounts and restrictive RLS prevents scoped direct payment/ledger access. Shared finance view suppresses incomplete aggregates, not incorrect subtotal; audit visibility temporarily narrows for the affected actor. Full functional/RLS regressions required before deployment.
- Receipt snapshot branch name from branches and cashier username from users; store commercial name missing from inspected organization schema/settings. No hardcoded name or new column before owner decision. Roll template remains stage 5; source store identity must be approved and snapshotted.
- Out of scope: returns, previous debt collection, cash withdrawals/deposits while open, sales history, offline sales and loyalty. No added workflow.
- Gate: rollback schema/contract/RLS checks passed, but full SQL suite refuses to run without safe fixtures. No persistent migration; changed RPC signatures not yet integrated into Dart. See [follow-up evidence and function audit](pos-cashier-ux-sql-review.md).

## Frontend-first sequencing (owner follow-up)
Owner requests frontend priority with SQL checks in parallel while CI runs. Stage 2 begins with tests against unchanged widgets; only fix demonstrated red regressions. Start with notice reactivity, Escape, text-focus shortcuts, repeat-scan selection, dialog controller lifecycle and customer selection. Server-dependent facets/payment/receipt contracts remain pending integration and no persistent deployment. Track CI by SHA; stop for review after stage 2, not after each test batch.


## Backend contract implementation checkpoint (2026-12-26)

- Approved visibility decision: **A** — blind expected cash is hidden from the cashier assigned to that uncounted open shift only. Authorized managers/accountants who are not that cashier retain financial visibility. Backend RLS enforcement belongs to the backend repair owner; this frontend change does not alter SQL.
- Shift summary uses typed data and preserves null sales/tenders before the first recorded count. The close flow uses a stable count-attempt UUID for retry and a new UUID plus reason for recount; closing sends the reviewed account/currency/count/expected/reason rows.
- Payment preview is tied to the saved draft UUID. The client uses server total/remaining and forwards the exact canonical preview plan as `p_expected_plan`; it never derives `p_expected_total` from `PosLine.total` or `PosBasket.estimate`.
- Retry recovery checks `pos_checkout_status` before resubmitting and reuses the exact frozen request/UUID. The basket JSON and frozen request formats remain unchanged.
- Typed repository models now cover shift session/open/summary/count/close, payment accounts/plan/tenders/change/remaining amount, held drafts and reconciliations. The allowed payment methods are the four SQL values: CASH, CARD, BANK_TRANSFER, E_WALLET.
- Tax remains server-authoritative; the client request line does not include a computed tax amount or total.

No database changes, Supabase integration, Flutter test execution or CI execution are claimed by this checkpoint.


### Backend contract gap to resolve

The approved rule says managers/accountants other than the shift cashier can see expected amounts before the first count. However, the current SQL contract returns null sales/tenders to every caller before a count, and `pos_expected_cash` records a count attempt rather than providing a read-only expected-cash preview. There is no role-aware read-only manager projection. The frontend intentionally does not invent a count or reconstruct expected cash from incomplete ledger data. Backend must add/clarify this contract before manager pre-count visibility can be completed.


- Stale checkout handling: ERP24 refreshes the saved server draft and asks the cashier to confirm the changed server total before re-preview. ERP22 triggers a fresh payment preview so updated FX/tender settlement is reviewed before another checkout.
