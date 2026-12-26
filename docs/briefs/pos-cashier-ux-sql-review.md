# POS cashier — SQL follow-up / function audit (2026-12-26)
Branch `fix/pos-cashier-ux`, base `merge/finance-inventory-pos` at `34270b7f673eae9d99d6c4e5fafafcce3bdb1f92`. No merge or persistent migration. Owner explicitly superseded the earlier isolated-only restriction for `mgtkjmkaydqrugvhplci` (test vaude store with claude), subject to SQL review. No paid resources.
 
## Verified environment and actual results
- Live read-only: zero public names matching `^pos_`; one active terminal, one terminal assignment, one open shift; two active cash accounts, two active price lists, three active customers, 46 active variants, one current open fiscal period. Sole existing assigned shift cannot be a disposable full-flow fixture. App config is build-time; repo points to target but injected runtime URL is not visible.
- Original 57 dry-run: `BEGIN; SET LOCAL lock_timeout='2s'; SET LOCAL statement_timeout='20s'; [57 without COMMIT]; SELECT checks; ROLLBACK;` returned `durable_count=false, independent_facets=false, preview_confirmation=false`.
- First revised dry-run caught PostgreSQL `42601` dollar-delimiter syntax error; corrected and reran. Revised checks: all five booleans true (durable count, independent facets, preview confirmation, remaining tender, private count table); 9 restrictive SELECT policies. This is executed SQL, not merely static review.
- Combined revised 57 + updated `57_pos_cashier_tests.sql` in same rollback transaction with `pos.test.contract_only=on`: **contract assertions passed**. Includes RPC signatures, anon/authenticated execute grants, private table grants, absence of legacy bypass overloads, and restrictive policies. This mode deliberately skips fixture flow.
- Full suite (without contract-only): PostgreSQL **P0001**: `Provide all disposable POS test fixtures; refusing to auto-select production records`. No business-flow assertions ran. It correctly refuses to select live records.
- Authenticated read-only regression against the existing open shift (no count or ledger writes, only aggregate row counts): original policy visible payments=4, financial transactions=4; revised transactional schema 0/0 with same actor. Original 57 `pos_shift_summary`: tenders_hidden=false, sales_hidden=false; revised true/true. No monetary amounts or credentials output.
- Attempt to exercise count/retry/recount on the transient new table was declined by database tool; not retried. Persistent verification after rollback: no public POS RPC, no new table/policy, open shift still present. No counters/financial test records were created by these read-only assertions.
- SQL behavioral acceptance remains blocked: need explicit disposable test users including second authorized user, assigned terminal with two currencies, allowed active priced variant with stock, active credit customer and rate fixtures. Need missing-rate + actual changed-rate fixture cases in addition to stale-plan tampering (the latter is written, not run). No local Flutter/Dart/PG/psql/Docker/Supabase CLI. No widget tests or screenshots run, no stage-2 defect claimed fixed.

## Pending contract and compatibility
| RPC or data | Change | Consumer |
|---|---|---|
| pos_catalog_facets(session,list) | independent color/size/category ID arrays; same terminal, warehouse/list authorization | PosRepository + catalog filter state |
| pos_customer_context | additive native amounts per currency, global limit approved book FX; null on unresolved limit conversion | customer context dialog |
| pos_payment_preview | add p_uuid of saved draft, total/remaining and nested canonical plan | PosPayment auto-preview, save/reprice first |
| pos_remaining_tender | server native amount for exact residual, use other tenders only; reject when native precision cannot represent | remaining button |
| pos_checkout | required p_expected_plan compared against recomputation; includes same request in frozen UUID | PosCheckoutRecovery request serialization |
| pos_expected_cash | required attempt UUID; optional reason mandatory for recount; persistent review | count step (stable retry UUID) |
| pos_close_shift | required latest attempt UUID, exact counts and expected; reasons supplied | close confirmation |
| pos_shift_summary | null sales/tenders before recorded count | close summary UI handles null, not 0 |
| pos_sale_snapshot | branch name and cashier username; persisted in successful checkout response | receipt, commercial name still unresolved |
The signature changes are intentionally not backward-compatible. Do not deploy pending SQL separately from Dart integration. No guessed commercial name or denomination configuration. Existing public pos RPCs absent on target; this migration creates them.
 
## Safety and follow-up
- The new private count evidence table is RLS-enabled; API roles cannot read/modify it. Count attempt writes are append-only through RPC, retries immutable, recount reason required. Close locks and validates most recent actor attempt and current cash before posting; direct cash reconciliation DML is denied for POS-linked rows; existing reversal path retained. Verify legacy rows and clerk/manager/accountant combinations before deployment.
- Restrictive RLS ANDs original permissions for affected cashier/manager awaiting initial count. Payments, financial transactions, reconciliation, child lines/allocations, journal/ledger and audit are restricted; account balance view hides incomplete rows and open-documents view hides affected sale rather than showing false outstanding. Audit restrictions are intentionally conservative for amount-bearing entity types; may temporarily hide historical audit rows for that actor. Shared analytics and other security-definer RPCs need full regression. The blind count cannot make a cashier forget opening and sales they handled, and cash change availability validation can expose a yes/no threshold; absolute inference secrecy is not established by these tests.
- Company schema inspection: `branches.name` and `users.username` exist, no company/organization commercial-name field found (supplier company_name is not own store). No setting for commercial name among eight live setting keys; no denominations in currencies. Owner decision required before adding column or key; no guessed names or denomination list. The receipt shared roll renderer remains a later phase.
- Split change not implemented. Current plan supports one cash OUT with parent cash IN. Two-currency split would need multiple child OUT rows with distinct native amounts/accounts/book FX; for each cash parent, net source must match sum of converted child values exactly under current 4-decimal and allocation guards, then operational FX determines settlement. Validate per-currency drawdown (aggregate same-currency changes), prohibit card parent, record journal FX differences/rounding and receipt/shift totals per currency, preserve atomic/retry identity. Never sum native currencies. Recommend retain one change currency until accounting owner requests split; costs include DTO + payment planner/post guards, additional tests, accounting review and receipt/close updates.
 
## Functional audit of existing branch (static unless explicitly runtime above)
Status = code-path assessment of existing UI/application, not end-to-end success. All business RPCs pending in the target.
| Function | Status | Evidence and gaps |
|---|---|---|
| Open shift | Incomplete | PosRepository/PosController calls pos_open_shift, 57 validates assignment, per-currency opening and UUID; live missing, existing fixture cannot test. |
| Scan and search | Incorrect | pos_sale.dart:61–66 selects last row after scan, controller orders scan with queue; paged pos_catalog_lookup, current client facets derive from loaded rows. Independent facets SQL pending. |
| Basket | Incorrect | pos_sale.dart:161–164 generic delete/numpad/Escape shortcuts; quantity money field; removal undo, encrypted persistence paths exist. |
| Discount | Incomplete | pos_controller.dart:201–205 cap check and server save/discount policy; real authorization, tax and margin tests absent. |
| Price lists | Incomplete | PosRepository.lists uses get_allowed_price_lists; pos_save_draft and price refresh server contracts; no end-to-end currency/reprice proof. |
| Customer | Incorrect | pos_controller.dart:217/232 context; existing single invoice-currency balance and duplicated picker/search; per-currency aggregate SQL pending, credit display not updated. |
| Hold | Incomplete | pos_controller.dart:265 and pos_sale.dart:137, held RPC lists drafts; errors/retry and ascending/descending UI missing. |
| Payment | Incorrect | pos_payment.dart:73–114, manual preview, button keys used for errors, client remaining/quick denomination logic; no preview binding until revised pending SQL; mixed tender planner present, no behavioral proof. |
| Receipt/print | Incorrect | original 8-line fixed page, raw labels, absent authoritative store identity; shared PrintDocumentService used; no printer/roll check. |
| Close/reverse | Incorrect | original 57 pos_shift_summary leaks amounts and pos_expected_cash not persisted; live direct access proved. Revised RLS read-only tests pass; close/reversal functional tests blocked. |
| Disconnection | Static sound path | pos_controller.dart:44–50, 271–288 blocks offline pay, frozen UUID recovery and encrypted local basket; disabled reason missing, no device/network test. Not a passed runtime check. |
| Permissions | Incorrect | 57 requires branch/permission/owner in RPC; live direct read bypass before count. New restrictive RLS is only dry-run verified for one cashier; need role matrix. |
| Returns | Absent in POS | Existing broad ERP returns functions do not imply POS return route; out of Brief. |
| Prior debt receipt | Absent in POS | ERP payments do not imply this POS workflow; out of Brief. |
| Cash in/out during shift | Absent in POS | No dedicated POS drawer workflow; out of Brief. |
| Sales history/offline checkout/loyalty | Absent/out of scope | No implementation requested. |
 
## Stage gate
Stop at backend review: no persistent migration while full SQL fails/was declined, no Dart changes and no test claims without actual RED and GREEN. To proceed, agree on safe disposable fixtures (or dedicated free local/clone execution environment); provide commercial-name source and denomination configuration decision, and enable Flutter runner/CI for stage 2. Review additional finance-view behavior before applying RLS. Repeat full SQL and preserve branch independence.

## Frontend-first waiting-period SQL verification (2026-12-26)
- Actual read-only FX and rounding probe on target: original test checked SQLERRM and failed despite ERP15 SQLSTATE. Verified erp.raise_err sets the ERP code via ERRCODE and localized text via SQLERRM. Corrected regression checks to SQLSTATE; missing operational FX and missing book FX, USD 0.01 HALF_UP and SYP 10-unit increment HALF_UP all passed.
- Revised fixture runner adapts foreign amount to configured FX/minor units rather than assuming 1 SYP settles positive USD; tests historical approved quote vs current confirmation and pre-first-quote rejection. Revised contract-only mode passed under rollback. Full fixture runner still not executed beyond fixture gate.
- Actual read-only private planner SQL probe, using real configured terminal/FX accounts but null session (no shift, sales, payment or ledger writes): mixed two currencies, cash change in different currency, missing FX, distinct historical quote and insufficient drawer rejection **passed**. The planner is private and normally called after a validated session. This is not confirmation/POST or accounting test. Reproducible in 57_pos_cashier_plan_tests.sql, with all DDL and test execution inside rollback.
- Active target has zero terminals linked to a default bank account and zero eligible bank accounts; multi-method CARD/BANK_TRANSFER/E_WALLET cannot be tested there without approved test fixture configuration. No account invented/changed.
- Frontend now first by owner request; CI red tests in d99b9231. Do not hold UI-only work on SQL fixture gate; server-dependent integration/roll and final acceptance remain gated.


## Additional read-only blind-count coverage during frontend CI (2026-12-26)
- On the live team schema before 57, the existing cashier actor can read 4 payment journal headers and 9 journal lines for the open shift. No amounts were returned. Under the already proposed 57, a rollback probe returned 0 headers and 0 direct lines, but **6 affected GL accounts still appeared** in `v_account_balances` with partial balances (RED). This is not a claim that the proposed journal RLS had failed; the aggregate was the gap.
- The pending migration now omits affected GL accounts from the invoker view using a scoped boolean helper. Revised rollback probe: **0 / 0 / 0**, with 4 actual payment journals checked (GREEN); a separate persistent read confirmed zero public POS functions and no GL helper after rollback. No migration was applied. Read-only regression source: `57_pos_cashier_blind_journal_tests.sql` (requires an explicit uncounted fixture; same assertions as the executed probe).
- Existing expense-review SECURITY DEFINER can return individual expense amounts and session IDs to users holding the separate financial review permission; no disposable shift-expense/money-transfer fixture was available to validate that path. It does not return the expected cash total. Further indirect reconstruction risks and non-POS accounting-report behavior under dual roles require targeted fixture testing; do not claim exhaustive adversarial blind-count acceptance.
