# Owners/transfers development foundation test

Status: implementation in draft PR #346; compile, full-suite, and real-device validation are not yet all green. Original base main b22c81b17c68c6b4e9c9f38dc7bc61f25b5e9fa4 (#344). Chronological attempts below.
| Rule/template/skill/guard | Applied? | Prevented error? Evidence | Miss/conflict | Proposal |
|---|---|---|---|---|
| AGENTS / build-screen | Yes, design and implementation | Seven committed briefs preceded Dart; review checklist and iterative CI | Local clone unavailable; no visual acceptance | Finish CI and review actual widgets |
| screen-spec + cards | Yes | O1 CRUD, T1 read-only with explicitly permitted creation; O2 central editor, O3/T3 detail, O4/T2 transaction | O3 uses subordinate cards and Core pagination in one scrolling detail; runtime not yet verified | Verify at all widths |
| screen-data-contract | Yes, source inspection | O1 parties.view independent; T1 OR vs write AND account association; status DRAFT explicit | PostgREST sort/search, REST/JWT and active sum unverified | Fixture/API tests; backend request for gap |
| screen-layout-architect | Yes, code and matrix | Phone/desktop section order, fixed operation footer and money groups | No rendered evidence | Constraints tests at 360/600/900/1200 |
| screen-ux-review | Yes, source review | P0 safety: POS owner cash excluded by 72; P1 false zero/unknown RLS; P1 ambiguous timeout | no screenshot/interaction evidence | Fail closed; explicit pending and confirmation states |
| UI UX Pro Max 2.15 | Advisory CSV rows Flutter 13/25/43/44, UX 28/33/36/37 | Review constraints, async, focus, errors, semantics, large text, contrast, status not color-only | advisory newer framework examples not authority | Existing ScreenEngine, AppFieldShell/tokens, AR/EN and actual tests |
| core-usage | Yes, signatures and consumers | CrudCapabilities explicitly disable bulk/duplicate; picker fromSource exists; detail/editor signatures inspected | shared components preserve established lifecycle; tests still pending | verify runtime against Core |
| Screen standard / FIN-UX / P-30 | Yes, code and matrix | one stats group, no cross-currency totals, stable route/key intent, equivalent access does not wipe draft | missing runtime proof | tests after Dart |
| SQL53 + 58 vs S33 | Yes, source review | SQL53 sets rate null same currency, otherwise received/sent; SQL58 requires DRAFT and returns fx_difference_base | S33 describes input rate/derived equivalent and reason; reason table contract absent | SQL wins; no manual rate/reason |
| SQL53 + 72 + 80 vs S36 | Yes, source review | OUT/IN, no allocations, reason GL; 72 excludes owner types, 80 patches sale lock and not owner check | active owner guard/permission wrapper unproved | bank-only proposal, active owner/branch guard server request |
| B75 vs S72 | Yes | existing save_party_role only customer/supplier, no unsafe two-step party creation | owner+party atomic creation absent | pending migration proposal after contract approved |
| Architecture/translation/size guards | CI attempted; not all complete | layer-baseline shrink step passed before main advanced; sidebar uniqueness test detected duplicate glyph | full architecture-suite evidence still pending | preserve guards and run against current main |
| screen-builder/ui-review/pre-pr-review | Applied / in progress | Seven Core-based screen roots, registry, typed ports, permission and scope review, migrations isolated | no rendered screenshot; CI not green | complete review with actual widget results |
| CI / widget / domain tests | Tests added and CI attempted | baseline docs CI passed; code CI found syntax/import/sidebar errors | flutter/dart not present locally; full shards cancelled after new commits | record results and repair actual failures before review |
| Live SQL / Supabase | Deliberately not run | no production/test DB changes | RLS/deployment not validated by this task | obtain explicit owner approval for live checks |

## Foundation status discrepancy
Source status doc lists 2A–3C unmerged, but GitHub PR metadata and commit compare to base main show merged=true, target main and behind_by=0 for each:
| Stage | PR | Merge SHA | main ahead / behind |
|---|---|---|---|
| 2A | #337 | 366b50e2a5d6a66528a1a7ef247501cced43d6e7 | 62 / 0 |
| 3A | #338 | 75be60347363bd1057e935624d2e26c14ad196f5 | 60 / 0 |
| 3B | #339 | c30eab9411117dbffeff5cf155073dbd7ce18357 | 58 / 0 |
| 3C | #340 | 40df6f90c0bc2eb511ed46670fd413874cefc4c4 | 56 / 0 |

Merged status is verified; not evidence that new screens pass CI. No 4B or later repairs included. Do not change the historical status document as part of this checkpoint.

## First-attempt failures / capabilities
- Local git clone via configured host first failed certificate validation; using trusted environment CA then failed missing Git credentials. GitHub connector read and branch creation succeeded. No SSL verification disabled.
- flutter --version and dart --version both failed command not found (exit 127), so analyze/test/pubs and local runtime/screenshots not runnable. Not a failing guard test.
- No guard or CI run on new code at this checkpoint; append first CI/guard output before each repair when implementation begins.
- Decisions: [backend requests](../backend/OWNERS_TRANSFERS_REQUESTS.md). Review checkpoint only; no new screens or registry entries claimed yet.

## Checkpoint 2 — implementation contracts
- Documentation checkpoint CI [52387089824](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52387089824) completed success for da5a754; not UI evidence.
- Pending migrations 91/92 and rollback files drafted, no SQL execution. Owner/transfer typed domain and REST repository implemented with contract tests; related-identity sort follows existing PartyQueries. No route or screen built in this checkpoint.
- New tests cover percentage, sorting, unknown joins, Decimal amounts, DRAFT payload, server rate preview, typed ERP mapping, lost post read-back and ambiguous create. CI for this new commit pending; report any first failures before correcting.

- **First code CI failure (before fix):** [52391298861 / Analyze](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52391298861/job/162056254481) reported `expected_token` at transfer_repository_impl.dart:119:51 (`Expected to find ')'`, trailing comma after named-parameter braces). Fixed syntax only; no guard or baseline modification. Shard outcomes still pending when this was recorded.

- CI `52391633669` Analyze succeeded after syntax correction; full shards still running at checkpoint.
- O1–O3 implementation: shared CRUD/EntityEditor/detail, embedded subordinate cards and Core pagination (not a standalone list); no Core API changes. Exact counts; active share explicitly unavailable pending aggregate contract. O4 and transfer UI remain separate checkpoints.

- First O1–O3 CI `52392435914`, Analyze `162060400573`: failed (unused `flutter/material.dart` in `owner_list_config.dart` line 1; warnings fatal). Removed import; also fixed cross-feature review findings by using PartiesRoutes boundary and Core access page. No guard or baseline relaxation. Earlier run `52391633669` full shards cancelled by new head; not a full pass.
- T1–T3 use CRUD/list counts, transaction EntityEditor, detail template. Reverse/cancel remain unavailable pending actual SQL contract. Sidebar uniqueness reviewed: `stockTransfers` already in inventory; new semantic Core icon with changelog. CI pending.

- Preflight review: the registry guard candidates are named *_screen.dart / *_page.dart or list-construction roots. T2 had been registered as a dialog-only file; renamed actual screen to transfer_editor_screen.dart so registration remains truthful. O2 is registered as shared entry in O1/O3; no exceptions. O4 and its reversal use shared transaction screen registration.
- O4 bank-only operation builds DRAFT header then IN/OUT line (no allocations), validates active owner, exact typed reason and linked bank before write, posts once and blocks retries after ambiguous/partial writes. Reverse from owner history requires payment.cancel + branch, explicit reason. Generic voucher reads accept owner types, generic editing remains disabled; statement path preserved. Server active-owner validation and cashier attribution still pending.
- O1 aggregate proposal 93: invoker authorization and missing percentage count; client falls back on unavailable, shows a non-blocking warning if known total != 100. ListStatsBar.standard chosen for fractional metric rather than coercing it into ListQueryStats int count contract. No stats Core API change.
- Added seven-screen width/direction/theme matrix (112 widget cases), domain payload/type tests, Cubit duplicate/scope/permission tests. Not passed until CI completes. Run 52393372598 in progress/queued at checkpoint.

- CI 52393372598 cancelled by subsequent checkpoint; no test pass claimed. First complete O1–O4/T1–T3 Analyze [52394508465 / 162068263335](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52394508465/job/162068263335) failed: four obsolete absolute imports after renaming transaction screen roots (transfer_detail_page, transfer_list_config, owner_detail_page, owner_history), with six cascading undefined-symbol errors. Correct imports; retain truthful screen roots/registry, no guard exceptions. Full shards had not completed when recorded.

- Post-review corrections: move owner writes to a dedicated Cubit (duplicate submission and equivalent access-refresh test), prevent duplicate draft-detail posting during busy state, show pending identifier/reload action, and stop further owner payment/reversal write stages when the captured user/branch scope changes. Server-side grants/atomicity remain mandatory; no bypass.

- Expanded responsive widget matrix to exercise loading, content, empty/no-results, refresh error, read-only and denied lists/details; editors dirty/permission refresh, busy and read-only with preserved draft across all matrix dimensions. Editor prerequisite/validation/partial-write failures and real platform visual review are still separate verification obligations; no passed result claimed before CI.

- **First guard failure:** run 52394508465 shard 0 job 162068263625, `test/shell/destinations_test.dart: no two visible entries share an icon`: expected 54, actual 53. `moneyTransfers` and `exchangeRates` both resolved to `Icons.currency_exchange`. Replace the transfer icon with `Icons.sync_alt` (distinct semantic navigation icon) and update Core changelog; no guard or exception change. The same run's five shards also reported compilation failures in opening_route_test, owners_transfers_layout_test, party_cubit_test from renamed imports already corrected in fcd1dd6; all were subsequently cancelled. No full-suite pass claimed.
- Main advanced independently by seven commits to 0f3fce576451a8c93b183163136205089e8fe2f5 and then sixteen in total to fed5111e9e8b90c27c3735a5e171751ca5088f06. Verified zero overlapping paths in the two diffs; synchronize feature branch with exact main blobs, including main's existing baseline shrink, not a feature change or guard weakening. No PR merge, no unrelated foundation-remediation implementation in this PR.

- Preflight check of `test/architecture/screen_standard_test.dart` found the registry/audit one-to-one inventory requirement. Added descriptions for each of the seven new registered source roots to `SCREEN_STANDARD_AUDIT.md`, not to exceptions; this prevents a predictable coverage mismatch. Added owner payment data tests for durable-header permission loss, ambiguous header timeout, and post-response reconciliation.

- CI 52395913530 Analyze job 162072173773 completed **success** on fcd1dd6 after the import/editor fixes. Full shards were still running at this checkpoint; the identified icon/audit issues must be validated on the next head, not claimed as passed here.

- **First widget-state failure:** run 52395913530 full shards 0–4 (jobs 162072174343, 162072174038, 162072174194, 162072174328, 162072174055) recorded all 48 O2/O4/T2 matrix cases failing `owners_transfers_layout_test.dart:245` (expected saving=true, got false after a single pump); list/detail matrix cases proceeded without assertion failures in these logs. Diagnose async stream/frame timing with an explicit repository-call count + canSave assertion, pump frames while the request is still in flight, then still assert actual busy state and disabled field. No assertion removed. Shards cancelled after main sync; no aggregate pass claimed.

- Reviewed the remaining multi-step write boundaries: transfer repository now rechecks captured authority after the pre-post detail read and before RPC (mock test); owner role creation checks it after duplicate lookup before insertion. Existing backend RLS is still authoritative. No permission/guard override.

- CI 52396542586 Analyze job 162074326915 completed **success** on 5de39ed, after main sync, navigation correction, audit inventory and owner payment data tests. Full shards did not yet finish when preparing the widget-state timing correction.
