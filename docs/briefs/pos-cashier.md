# POS cashier — Screen Design Brief (Phase C)
Date: 2026-12-26 · base 6661866e5 · Web first; no live migration.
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
| POS-05 scoped CRUD list of drafts | same session DRAFT sales, customer, lines, count, age and total; warnings / refresh | sales.create; resume/delete draft only |
| POS-07 wizard | server session count, totals per method/currency, blind counts and discrepancies | reconcile.cash + pos.session or pos.manage within branch; reverse accounting.post or reconcile.cash+pos.manage |
| POS-09 contextual read-only list | branch_stock_lookup(variant, current branch); branch, warehouse, on-hand/available | inventory.view_other_branches; no sale/transfer |
Sidebar entry POS-01 only; POS workspace top-level outside main shell, explicit exit returns safely to home or /pos. Direct /pos/sale validates session; no session goes to /pos. Child actions return to same basket; browser refresh restores user/session-scoped basket; logout never exposes another user's basket.

## Layout wireframes (logical start/end, mirror RTL)
Every header contains identity, elapsed shift, price type, connection, held count where shift active; all three sizes use fixed action/summary. Phone: no whole-page scroll, one body scroll, safe area and keyboard considered.
| Screen | ≥1200 | 600–1199 | <600 |
|---|---|---|---|
| Open | [terminal & status] [currency counts] / [open] | [terminal][counts compact] / [open] | [terminal] / [counts scroll] / [open fixed] |
| Sale | [cart rows / TOTAL / PAY] [scan / filters / catalog] | [cart compact / TOTAL / PAY][scan / results compact] | [scan] / [cart scroll] / [TOTAL + PAY fixed] ; catalog bottom sheet |
| Payment | [payment lines & keypad] [required / remaining / change / confirm] | [methods + lines][remaining / confirm] | [required / remaining] / [lines scroll] / [change + confirm fixed] |
| Receipt | [receipt preview] [paid / change / print / new] | [receipt][actions] | [number / paid / change] / [receipt scroll] / [new fixed] |
| Held | [search / count / sort] / [card grid details] | [search / sort] / [two-column cards] | [search / sort] / [cards scroll] |
| Close | [session summary][count all currencies] → [discrepancies / reasons] / [confirm] | [summary][counts] → [review] / [confirm] | [summary without expected] / [count scroll] → [differences/reasons] / [confirm fixed] |
| Other branches | [variant heading] / [branch | warehouse | available] / [close] | compact table / close | [warehouse cards scroll] / [close fixed] |
Alternative rejected: catalog-first with scrolling total (slow glance and more taps); cart-first trade-off is catalog sheet on phone.
Blind count approved by task: expected and amounts that reveal it withheld before all counts are entered; then reveal differences, require reason, confirm. If ledger changes after preview, require fresh review.

## Capabilities / implementation constraints
- Search yes: barcode exact, name/SKU server search; category/color/size and available-only default. Stable variant id; bounded/paged results; filter before page, explicit error/no match, not fabricated inventory. Catalog browse and matrix only when real variant rows exist.
- Held yes: cards, search customer/number, age/time, newest/oldest stable by id, server count and grouped currency totals if available; resume/refresh/delete with confirmation. No stock reservation. CrudListScreen + Card renderer for independent list; no duplicate, add, bulk, export, active toggle or generic edit of posted sale. POS-09 read-only scoped contextual section, no mutation.
- Composite documents: header, lines, sticky totals, guarded lifecycle; no page-level scrolling; no arbitrary new entity editor. PosLayout new Core addition, documented exception for dedicated workspace (owner requests T7); use existing AppScanInput/ScanService, AppButton/AppIconButton/AppTextField, Money/AmountFormatter/AppMoneyDisplayBatch/AppBatchedMoneyText, existing money input and entity picker source. Add large numeric input/keypad only if actual Core gap. Use standard WizardScaffold and transaction dialog where appropriate.
- Default terminal assigned/default then stable eligible; base currency first, explicit count (zero valid); party never preselected except explicit context; suggested price list if allowed. Payment accounts constrained to terminal cashbox/default bank, no arbitrary account guessing.
- HID: sequential queue with charset normalization before lookup; cache keyed by session/warehouse/list/currency and invalidated on context/reprice/checkout; focus restoration except active editor/modal; success/error text plus flash/sound toggle. F2/F4/F6/F8/F9, +/-, Delete, Enter/Esc with visible touch equivalents since browser intercepts keys.
- Quantity is editable; price is not. ERP24/25/26/19, insufficient stock ERP04, warehouse ERP11, permissions ERP16, shift ERP22 and ERP12 mapped via existing localized error system. No cost projection. Discount amount/percent stored as amount; server caps and price validation authoritative.
- Cash, card, bank transfer, wallet only when authorized account mapping exists. FX from operational conversion, not invented cross rates; separate transaction/book and settlement rates per existing payment core. Net change only against CASH; explicit currency and rounding. Do not equate different currencies. Partial only with selected customer/due date and explicit confirmation; credit limit warning nonblocking.
- Pending migration 57 atomic save, checkout, server expected/close; retry UUID stable and status lookup before retry, changed payload forbidden for completed UUID. Keep basket through errors/refresh; no offline completion. Busy guard; clear only after verified server success. Reject unknown or unapproved finance/account mapping.
- Opening/closing and draft scope: no assumed access; backend derives branch/terminal/cash account from session. Separate SQL tests and rollback. Never apply without approval.
- Local storage: minimize payload to draft IDs, quantities and amounts under user/session isolation; no credentials; prevent cross-user restore. Connectivity banner; stale data marked; server errors preserve entry.
- Localize enum AppKey ar/en + registry; RTL visual layout follows core; native number input accepts Arabic/English digits, bidi-isolated money, semantic text + color, tabular numbers. AA light/dark; ≥48dp targets, ≥64dp pay; keyboard focus visible, restore scan on modal dismissal.
- Printing: shared PrintDocumentService, immutable receipt snapshot 80/58 widths; retry print does not retry sale; share when platform supports, fallback PDF.
- States: loading, confirmed empty/no results, denied (not empty), failed with retry, busy with mutation controls disabled, stale/offline blocking checkout, success receipt. No arbitrary zero when missing data; no fake controls.

## Verification & decisions
Base push and PR CI succeeded; recent push run was in progress at preflight. Executor lacks authenticated git checkout and flutter/dart, so remote GitHub connector can inspect/commit and CI is required; visual and Windows claims require real runs.
Manual targets: widths 360/600/900/1200, RTL/LTR, light/dark, keyboard-only, Arabic keyboard HID burst, 100 lines, manager branch access, no terminal/list, no stock/price, discount cap, changed price, two currencies cash + change, credit vs no customer, timeout same UUID, paper 58/80/printer failure, blind close with difference/reverse. Real scanner/printer and JWT roles require owner test.
Three checkpoints: shift/sale/held, payment/receipt, close. Migration 57 remains pending. Design choices: mirror logical panes, cart-first phone, server rejects unsafe FX/account configurations; exceptional methods require real terminal-account association, never inference from account name.
