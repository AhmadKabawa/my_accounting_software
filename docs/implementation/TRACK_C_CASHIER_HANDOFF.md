# Track C — cashier delivery and handoff / مسار الكاشير

Owner priority (2026-12-28): expense from the cashier first, then C1 documents, then C2 collections. D1 reports is separate and not touched here. Source brief: owner-provided PARALLEL_TRACKS_C_D_PROMPTS.md; scope summarized below.
Branch: `feat/c1-pos-documents`; base: `main@95bda32444276b50befc8ebddd08215fe89245f8`. Parallel repair at start: `fix/development-foundation-audit@272ec6d57f444843c8010dcb0a9088e6233217d7`.

## Task board (update this file each handoff)

| ID | Task | State at start | Acceptance / next action |
|---|---|---|---|
| C0.1 | Cashier add expense | SQL acceptance passed; UI/HTTP acceptance pending | Verify entry, shift/account/currency binding, draft/post and retries; close verified gaps with isolated tests. |
| C0.2 | Expense backend 74 | Applied test only; SQL acceptance passed | Do not reapply; test deployment version 20261228131546. External REST/JWT/UI remains pending. |
| C1.1 | 58/80 receipt invoice barcode | Implemented in code; CI pending | Use Core print; decode exact invoice number, no extra financial data. |
| C1.2 | Scan receipt in /sales | Pending | Find exact authorized invoice; not-found/denied; existing return route and dirty guard. |
| C1.3 | Z closed shift | Pending | Use authorized `pos_closed_shift_detail` (75 pending); native currency groups, print failure retry. |
| C1.4 | X open shift | Pending | Privileged contract only; blind count cashier cannot receive expected cash. Keep new files; defer attaching to 4B history UI. |
| C2 | Collect customer debt during shift | Owner decision + backend preflight pending | Check post_payment/72 and N-06; confirm CASHIER authority, stable request ID and allocation. New branch feat/c2-pos-collections once C1 accepted. |
| D1 | Reports center | Out of scope | Separate branch feat/d1-reports-center; no report changes in C. |

## C0 screen and data brief

Existing entry: /pos/sale compound document (PosLayout); Add expense is a transaction dialog, not a new CRUD screen. Preserve basket, scan focus and held invoices. Finance editor reuses the existing transaction dialog, single body scroll, fixed summary/actions, category, amount, date, optional receipt; branch/account/currency supplied by the open shift, never editable. No list, search, bulk, duplicate, export or new Core component. Keep validation, dirty exit, busy guard, retry and localized errors. Check 360 and 1200, RTL/LTR.
 
| Contract | Authority / constraint |
|---|---|
| pos_expense_context(session) | 74; own open shift, finance.expenses, operating branch. Fail closed if no/ambiguous cash account; no expected cash. |
| Existing finance draft | Existing expense editor/repository; fixed server-selected branch, account, currency; do not introduce a second posting path. |
| pos_post_expense(session, expenseId) | 74; atomic post and movement linked to the exact shift/account; retry same posted expense ID; no expected balance. |
| pos_my_shift_expenses | 74; own shift read-only rows/count, no drawer balance. Existing history files belong to 4B; do not modify. |

## C1.1 receipt barcode brief

Existing /pos/sale receipt (composite read-only document). Same two receipt print actions 58/80, same continuous-roll physical dimensions, text, currencies, totals, copy, new sale, busy and failure/retry behavior. No new screen, route, new Core API, permissions or packages. Authoritative data: posted receipt `invoice_number` (exact server string; no amount, party, branch, ID or secret encoded). Code128 via Core PrintBarcodeElement/PrintComposer; display human-readable value. If absent or unsupported, keep the textual receipt printable, do not manufacture a barcode; physical scan needs acceptance. No server writes. C1.2 exact scoped scan is separate and not yet implemented. Verify composition at both widths, exact value including leading zeros, invalid/missing values, text preservation, and later physical print/scan.

## Working pattern and boundaries

- Read AGENTS.md, screen type and selected recipe, applicable project skills and current source. Brief and contract precede Dart. Feature-first, domain pure, data handles RPC, presentation no direct Data/RPC; no cross-feature internals (use route/composition contracts). Money/Decimal, Core, AppKey ar/en, scope fail-closed.
- Small commits by concern (docs, tests, isolated implementation, additive integration). Before changing any file check repair branch overlap; do not modify pos_controller*, pos_catalog*, pos_close.dart, pos_shift_history*, pos_shift_expenses*, purchasing/returns or inventory/damaged. Shared router/registry/BACKEND_REQUESTS additions last. No format-all.
- Coordinate migrations: reserve 80–89 for C, 90–99 for D, leave 76–79 for repair; confirm with other implementer. Any new SQL has rollback and tests, stays pending. Do not execute SQL, deploy, merge or force-push without owner approval.
- Test each change against its explicit failure cases; do not relax architecture guards. GitHub Actions only for Flutter: Analyze, all five full test shards and gate on actual branch SHA. After Analyze work independently if possible; otherwise wait as instructed in the brief, then check all statuses. Record SHA, run URL, omissions and manual acceptance status. Do not mark runtime verified from fakes or a green CI.
- After repair merges, refresh main into this branch and recheck overlap and full CI. Open a draft PR only when a delivery batch is ready; never merge automatically.

## Progress / handoff log

- 2026-12-28: branch created from current main; owner brief, AGENTS.md, screen decision and transaction/composite/report recipes read. Found existing cashier-expense editor, RPC adapter, 74/75 pending SQL and approved expense contract in docs/briefs/pos-cashier-actions-shift-history.md. No implementation or deployment claimed. Next: check expense flow, permissions, retry, and existing tests before any Dart edit.

- C0 preflight: source shows own-shift scope, fixed branch/account/currency, existing draft ID retry, and receipt-only retry after confirmed posting. Migration 72 is documented applied on test; 74 and 75 still unverified. Repair 0A **already modifies** pos_expense_remote.dart, pos_expense_editor.dart and expense_submission.dart + tests (typed failures); do not duplicate or overwrite them. Found follow-up: ExpenseSubmission must bind initiating user, recheck after asynchronous detail/save before retry RPC, and report unknown outcomes when a draft insert response is lost. Coordinate with repair 4A/5A after merge; do not make competing edits. No new accounting policy.
- C0 SQL regression commit `53520a23`: another cashier cannot read posting context or post another owner's draft even with same branch/permissions; closed context returns only SHIFT_CHANGED; no foreign expense posting effects. Only test file changed, not SQL functions; SQL execution requires isolated DB and owner approval.
- Capabilities: source and write access via GitHub connector, branch and docs pushed; direct Git transport failed TLS certificate validation, Flutter/Dart executables absent. CI is the available Flutter verification route. No actual browser, printer, scanner, REST/JWT/RLS or database execution performed.

- C1.1 implementation `c64adc72`: extracted receipt composition into pos_receipt_document.dart, uses Code128 with actual posted invoice number on 58/80 roll. Invalid or missing barcode leaves text print usable, retry uses unchanged receipt. Added content tests for both widths, currencies, leading zeros and invalid values. Follow-up tightened validation to reject all control characters. No new Core services, translation keys, or protected POS/finance files. Physical printing and scanning not verified.
- CI: follow [branch Flutter CI](https://github.com/AhmadKabawa/my_accounting_software/actions?query=branch%3Afeat%2Fc1-pos-documents) for latest exact head. First code run [52301772175](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52301772175) was pending when checked; superseding commits may cancel it. No successful test claim until Analyze + five full shards + gate are green.
- NEXT: check CI on the latest head; resume C0 after coordination with repair 0A/4A and owner-approved isolated SQL/REST verification of migration 74. In the meantime C1.2 authorized exact invoice scan, then X/Z composition on new files; history UI attachment waits for 4B. C2 requires explicit owner approval for cashier debt collections.

- Live read-only migration ledger check (Supabase connector list_migrations, 2026-12-28): active healthy project **test vaude store with claude**, 186 registered migrations; latest `20261228002912 / 72_pos_drawer_financial_movements` matches the repository application record. No 74_pos_shift_expenses or 75_pos_shift_history registration found. This does not prove that no manual RPC definitions exist; actual RPC existence/privileges, isolated SQL test/rollback and REST/JWT/RLS remain unverified. No SQL query, migration, mutation or production access. Owner approval needed before isolated application/testing, and repair 0A must land before touching its editor files.

- Added independent Dart regression file `test/features/finance/expenses/pos_expense_submission_safety_test.dart`: overlapping submissions save/post exactly one expense; POS rejects draft-only and alternate currency before a write. Reuses existing fake and production submission; does not change files owned by repair 0A. CI pending. These tests complement SQL tests, not evidence of live posting.

- Owner approval received for 74 test deployment. Dry run and post-application synthetic SQL acceptance passed (two currencies, actual CASHIER/ACCOUNTANT roles, authenticated draft creation/RLS, posting, exact journal, correct shift, duplicate retry, invalid account/owner, scoped list, close). Version `20261228131546`; registry SQL exact; rollback rehearsal passed; zero residual test records. See [applied migration verification](../backend/applied_migrations/2026-12-28/reports/74_pos_shift_expenses_verification.md). No more SQL deployments without approval; 75 pending. HTTP and UI not verified. Old pending filenames archived; other repair-branch references must be reconciled at integration, no main merge.

## C1.2 exact invoice scan brief — before implementation

- Existing read-only `/sales` invoice tab (including POS return-search entry and current-shift sales entry). Use the existing CrudList toolbar slot, AppIconButton, AppScanInput and shared AppFormDialog; do not alter global search, return tabs or Core. Localize the entry, invalid input and branch-selection hint. Open invoice detail first (existing return action still checks permission and server eligibility), never create a return directly from a scan.
- Exact, case-sensitive equality of the normalized posted invoice number; branch is mandatory (POS entry always wins over a user filter, otherwise explicit filter or AccessCubit selected branch). POS shift entry also restricts session. No fuzzy first-match or unbounded pagination. DB preflight: public.sales has authenticated SELECT + branch RLS; invoice_number is unique within branch, document status must be POSTED. Read only the id/number/branch/session/status; limit 2 and reject anything except a single exact verified match. Recheck using the existing get_sales_history_document RPC (enforces sales.view and branch scope), then route with SalesRoutes.push preserving POS guard and original context. Auth, branch and page context must still be valid after await. No migration needed. Because receipt barcode is branch-local, a same-number invoice in another branch cannot be distinguished by the printed barcode alone; operator must confirm the displayed invoice/branch before refunding.
- Error/empty/wrong branch/wrong shift/malformed/ambiguous results stay in the scan dialog with localized feedback; busy guard prevents duplicate navigation. No receipt or payment details are returned by barcode lookup itself. No product barcode lookup. Keep cashiers' blind-count protections. Test query contract, exact match, zero/ambiguous/foreign/malformed results, scope checks, busy/close behavior, keyboard/manual and physical scanner acceptance; run Flutter CI (device acceptance manual).
- CI for archive head 9a352df4: [52303227126](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52303227126) pending when observed. No merge from or into main per owner's instruction.

- C1.2 implementation batch: dedicated SalesInvoiceLookup exact PostgREST query under branch RLS, second check via existing history-document RPC, localized invoice toolbar scanner with shared dialog and busy/access guard. Preserves branch/session and POS route extra; existing return workflow unchanged. Rejects no/ambiguous/foreign/non-posted result, and barcode composition omits legacy invoice numbers that would change under scanner normalization. New data and dialog tests cover exact match, scope, permission, duplicate scan, stale access, mobile RTL and desktop. Not yet executed on Flutter runner; physical receipt/scan and real API acceptance still outstanding. 

## C1.3–C1.4 shift report brief — before implementation

Existing shift detail is read-only; report is an isolated print projection, not a new route or dashboard. Reuse Core PrintComposer, PrintDocumentService, receipt printer role and 58/80 mm continuous rolls; use AppButton/AppInlineBanner for retryable print action. Integration button in the history screen remains deferred to repair stage 4B; no changes to its files. The print composer is given a server-authorized snapshot by its caller, and the action must re-check current access before every print/retry. Do not query or calculate cash from the client.

| Report | Server source | Scope and eligibility | Content |
|---|---|---|---|
| Z | pos_closed_shift_detail(p_session), migration 75 **pending** | exact CLOSED session with close timestamp; own or authorized privileged branch | identity/branch ID/terminal/cashier/time/invoice count, native opening/receipts/cash refunds/expenses, each reconciliation counted/expected/difference/status/reversal/reason; no client total, no extra document IDs. Cash refunds only; customer-credit returns are on invoices. |
| X | pos_shift_history_entry metadata + pos_shift_balances(p_session) | exact OPEN session, server can_view_balances=true and matching session ID; server enforces other user's session and pos.manage/accounting.post + branch scope. Never print for blind cashier, even from a supplied stale payload. | snapshot as_of time, terminal/branch/cashier/invoice count, by native currency/payment method/account: opening, receipts, payouts, change, expected (server value); no reconciliation or invented amount. |

Live read-only inspection confirms X RPC requires the caller not be the shift cashier, OPEN status, pos.manage or accounting.post, and branch scope; it returns native decimal strings, currency code, method, account ID, session ID and as_of. X payload lacks currency decimal_places; show exact string via Money and use the exact returned scale (not inferred FX or rounded aggregate). Z only uses the typed pending-75 projection, whose monetary fields carry decimal_places. Print failure/cancellation never posts/closes anything. Verify two widths, both languages, mixed currencies, empty sections, closed and open mismatches, missing privilege, retry and stale access. Z is not live verified and 75 is not within approval to apply. No merge.
