# P6 — Final consolidation status (16 Dec 2026)

## Executive status

This is an evidence log. The initial inspection and blocked attempt below are historical; later addenda supersede their status. Current state: phase 1 has a real two-parent merge commit on its sync branch and a green PR #229, but that PR has not yet been merged into integration. Phase 2 is blocked by the explicit prohibition on backend and migration work; phase 3 has not yet started. No backend, migration, Supabase, rebase, squash, or force-push operation has been performed.

- Integration baseline inspected: `integration/pricing-ui-cat02-sales-units` at `67625877a14c041525710703dba5b9f786d054ec`.
- Trial baseline inspected: `trial/web-serial` at `657f5bde610d318ccdac39a986fb9f0971479123`.
- vscode compared against integration: `vscode` is diverged; compare reports 1 commit ahead and 643 behind integration.
- Initially created `sync/web-serial-into-integration` as a scaffold from the integration baseline. The later execution addendum records its actual merge result.
- No local Git shell, `git fetch`, `git merge --no-ff`, interactive conflict editor, `flutter pub get`, or local Flutter test command is available through the connected GitHub operations in this session. The GitHub connector can inspect refs/files and create commits/branches, but it does not expose a full tree checkout or tree SHA needed to construct a verified two-parent merge tree. A content-copy workaround would not satisfy the required manual three-way merge and could silently overwrite CAT-02 changes, so it was deliberately not used.

## Actions actually completed

1. Inspected `.github/workflows/flutter-ci.yml` on integration and trial.
2. Compared integration ↔ trial and integration ↔ vscode.
3. Inspected the parity checklists for variants, barcode, price and quantity.
4. Inspected the requested legacy PRs and their head branches where available.
5. Created `sync/web-serial-into-integration` from the integration baseline as the intended safe work branch.
6. Confirmed PR #227 was already closed and not merged; added a comment explaining the correct direction is trial → integration. No action was taken on its branch or merge controls.
7. Inspected the existing PR #228 and confirmed it is the opposite direction: `sync/integration-into-web-serial` → `trial/web-serial`. It is open and mergeable, but it is not the requested phase-1 PR and must not be used as a substitute.

## Phase 1 — trial/web-serial → integration

### Ref comparison

`compare_commits(integration, trial)` reports:

- Status: diverged.
- Trial ahead: 39 commits.
- Trial behind: 10 commits.
- Total trial-only commits reported: 39.
- Therefore the required 39-commit trial history is not currently an ancestor of integration.

The diff includes trial Web Serial/print work and shared CAT-02/print paths. Important trial-side paths observed:

| Path | Required decision |
|---|---|
| `.github/workflows/flutter-ci.yml` | Preserve both workflow definitions. Trial adds a push trigger for `trial/web-serial`; integration already has integration/** and vscode push triggers. Keep Analyze, five shards and CI gate unchanged. |
| `lib/app/core/platform/print/transport/web_serial/web_serial_print_transport.dart` | Trial implementation. |
| `lib/app/core/platform/print/transport/web_serial/web_serial_print_transport_stub.dart` | Trial implementation. |
| `lib/app/core/platform/print/transport/web_serial/web_serial_print_transport_web.dart` | Trial implementation. |
| `lib/app/core/platform/print/application/profile_resolver.dart` | Shared print overlap: preserve trial Web Serial profile handling and integration's CAT-02/print behavior by merging both edits; do not wholesale replace. |
| `lib/app/core/platform/print/device/printer_profile.dart` | Shared print overlap: merge both changes. |
| `lib/app/core/platform/print/encoding/escpos/escpos_label_encoder.dart` | Shared print overlap: merge both changes and retain regression tests. |
| `lib/app/core/platform/print/print.dart` | Keep Web Serial export plus integration print API. |
| `lib/app/core/platform/print/print_di.dart` | Keep Web Serial registration plus integration registrations. |
| `pubspec.yaml` | Union dependencies; retain `flutter_libserialport: ^0.6.0` and every integration dependency. |
| `pubspec.lock` | Generate from the union manifest with `flutter pub get`; do not hand-edit. Trial lock currently resolves `flutter_libserialport 0.6.0`. |
| `linux/flutter/generated_plugin_registrant.cc`, `linux/flutter/generated_plugins.cmake` | Keep generated serial plugin registration consistent with the final lockfile. |
| `macos/Flutter/GeneratedPluginRegistrant.swift` | Keep generated serial plugin registration consistent with the final lockfile. |
| `windows/flutter/generated_plugin_registrant.cc`, `windows/flutter/generated_plugins.cmake` | Keep generated serial plugin registration consistent with the final lockfile. |
| `docs/archive/reports/PRINT_WEB_SERIAL_TRIAL.md` | Retain trial report. |
| `docs/archive/reports/PRINT_TRIAL_MERGE_REPORT.md` | Merge with the integration print report; retain both histories. |
| `docs/design/specs/CAT-02_parity_checklist/barcode.md`, `price.md`, `quantity.md`, `variants.md` | Integration's current CAT-02 checklist state wins; retain any genuinely new trial evidence without reverting integration's D2/D9 decisions or test status. |
| `lib/app/features/catalog/products/details/**` and corresponding tests | Integration owns current CAT-02 sales-units/pricing/variants/barcode implementation. Where trial intentionally changed the same behavior, perform a three-way merge rather than taking either side wholesale. |

The full compare file list also includes the shared bulk-action bar, tabs, barcode table, pricing cubit/dialogs, sales-units table/controller, variants cubit/matrix presentation and their tests. These are conflict-review candidates, not a completed per-file resolution.

### Dependency and generated-file checks

- Trial `pubspec.yaml` includes `flutter_libserialport: ^0.6.0` and `web: ^1.1.0`.
- Trial `pubspec.lock` contains `flutter_libserialport 0.6.0`.
- Integration's workflow has PR triggers for all branches and push triggers for integration/** and vscode, but not trial.
- Trial's workflow adds the `trial/web-serial` push trigger.
- No dependency resolution or generated-file regeneration was run. CI must verify `flutter pub get` on the merged PR head.

### PR direction

- [PR #227](https://github.com/AhmadKabawa/my_accounting_software/pull/227): closed, not merged. Comment added to explain direction correction. Do not reopen, merge, resolve conflicts or update branch.
- [PR #228](https://github.com/AhmadKabawa/my_accounting_software/pull/228): open, mergeable, but head is `sync/integration-into-web-serial` and base is `trial/web-serial`; it is the opposite direction. Do not merge it for phase 1.
- Correct phase-1 PR (trial → integration): **not created**. It must not be created until the two-parent merge tree has been correctly resolved and checked.

## Phase 2 — vscode → integration

The compare reports `vscode` is diverged from integration with one commit ahead and 643 behind. The compare's unique vscode-side file changes are all backend/migration documentation or pending SQL migration artifacts, including:

- `docs/backend/BACKEND_REQUESTS.md`
- `docs/archive/reports/CAT-02_BACKEND_REPAIR_REPORT.md`
- `docs/backend/DATA_MODEL.md`
- `docs/backend/pending_migrations/15_*` through `26_*` (including SQL acceptance tests and helper functions).

The task explicitly prohibits backend work and migrations. These files must not be imported into the integration branch. No vscode merge branch or PR was created. This is a scope blocker: the only unique vscode-side commit visible in this comparison is backend/migration material, which is expressly out of scope. The owner must decide whether to keep that work separate or provide a UI-only vscode head for reconciliation.

## CI baseline and workflow contract

Workflow inspected: `.github/workflows/flutter-ci.yml`.

Required gates are:
- Analyze (`flutter analyze --no-fatal-infos`)
- Full tests shards 0, 1, 2, 3 and 4
- CI gate requiring Analyze and all five shards

On integration baseline `67625877a14c041525710703dba5b9f786d054ec`, GitHub Actions run [49917616339](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/49917616339) completed successfully:
- Analyze: success
- Shard 0: success
- Shard 1: success
- Shard 2: success
- Shard 3: success
- Shard 4: success
- CI gate: success

This is baseline evidence only; it does not validate any new merge head. No failed run was observed for this baseline, so no failure logs were applicable.

## Phase 3 — vscode readiness

No trial→integration merge has been performed, so the integration branch does not yet contain the 39 trial-only commits. No integration→vscode PR was opened because it would be a misleading readiness claim and would not include the requested Web Serial state. Therefore:
- No Draft PR titled `CAT-02 sales units unification + print + web-serial → vscode` exists from this run.
- No mergeable_state for that intended PR was established.
- The integration branch is **not ready** for owner merge into vscode.

## Parity checklist audit

Inspected:
- `docs/design/specs/CAT-02_parity_checklist/variants.md`
- `docs/design/specs/CAT-02_parity_checklist/barcode.md`
- `docs/design/specs/CAT-02_parity_checklist/price.md`
- `docs/design/specs/CAT-02_parity_checklist/quantity.md`

The checklists contain explicit Tested evidence for several completed items and leave many legacy parity items unchecked. No checkbox was changed in this run. Do not mark any unchecked row Tested without a matching focused test and a green CI run on the final merge head. Price-card header dispatch remains explicitly not fully tested; physical printer output remains untested.

## Legacy branch / PR audit (no automatic merges)

| PR | Branch comparison against integration | Classification |
|---|---|---|
| #202 Sales Units workspace | Head is 0 commits ahead / 187 behind integration | Merged or superseded by later integration history; no unique commit remains to import. |
| #205 pricing currency policy | Head is 0 ahead / 543 behind integration | Merged or superseded by later history; no unique commit remains to import. |
| #173 layout/descriptive/barcode follow-up | Head is 0 ahead / 1552 behind integration | Merged or superseded by later history; no unique commit remains to import. |
| #204 Sales Units continuation | Head is 162 ahead / 397 behind integration; 45 changed files | Divergent and not safe to merge automatically. Candidate behavior gaps are listed below for owner review. |
| #194 variant card information/unit clarity | Head is 5 ahead / 820 behind integration; 4 changed files | Function appears superseded: current integration has per-variant unit section/help in `variant_row_card_content.dart`, a separate new-variant unit picker in `variant_matrix_unit_picker.dart`, and responsive widget coverage in `variants_responsive_test.dart`. No import recommended. |
| #171 legacy pricing tab | Head is 15 ahead / 1635 behind integration | Old implementation is superseded by integrated P3 pricing ownership; do not merge. |
| #146 product images batch workspace | Head is 43 ahead / 2477 behind integration | Product-image workspace, outside this consolidation scope; do not merge here. |
| #144 live product preview | Head is 123 ahead / 2477 behind integration | Preview feature is separate from the requested sales-units/price/barcode/print/Web Serial consolidation; do not merge here. |
| #138 experimental barcode matrix | Head is 22 ahead / 2524 behind integration | Do not merge: proposed matrix behavior conflicts with D1 and fixed-table D9 decisions. |

### Candidate missing functionality from #204 (owner review only)

The following paths exist on `work/cat02-sales-units-continuation` but not at the same paths on current integration. They may represent useful behavior that was not carried into the newer implementation; this is a candidate list, not an instruction to merge the old branch:

- `lib/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_sales_actions.dart`: split-button actions for complete missing prices, pricing rules, market-cost entry, cost correction and base-currency display toggle. Verify whether each action is available through the current `ProductPricingHeader` / secondary tools before deciding.
- `lib/app/features/catalog/products/di/product_sales_units_variant_quick_add_dialog.dart`: focused color/size quick-add dialog for a new variant. Verify current variant creation UX before deciding.
- `lib/app/features/catalog/products/di/product_sales_units_toolbar_special_filters.dart`: saved/draft and broken-reference filters; price source/issue filters; barcode presence/source/type filters; in-stock/out-of-stock quantity filters. Verify current query/controller coverage before deciding.
- `lib/app/features/catalog/products/di/product_sales_units_toolbar_actions.part.dart`: tab-specific split-button navigation and actions. Verify current toolbar parity before deciding.
- `lib/app/features/catalog/products/details/pricing/presentation/widgets/product_quantity_sales_units_matrix.dart`: **do not import**; this is a matrix presentation and conflicts with D1/D9.

No candidate was copied into the integration branch. Owner review is required before any selective implementation.

## Fixed decisions to preserve

- D2 amended: saved product-color display-name rename remains permitted; preserve SKU, barcode, prices, IDs/temp IDs and `isProtected`.
- D9: one fixed `SalesUnitsTable`; no alternate quantity matrix.
- D3: no factory-barcode repeat option.
- D3 and D8 remain pending owner decisions; no backend or migration work was done.

## Exact remaining work

1. In a real Git checkout, fetch refs and run `git merge --no-ff origin/trial/web-serial` on `sync/web-serial-into-integration`.
2. Resolve each shared print and CAT-02 file with a true three-way merge using the decisions above; keep trial Web Serial code and generated registrants.
3. Generate `pubspec.lock` and plugin registrants using Flutter tooling; run CI on the PR head and inspect failed logs if any.
4. Merge the phase-1 PR with merge-commit method only after Analyze, shards 0–4 and CI gate pass on its latest head.
5. Revisit phase 2 only after the owner supplies a vscode change set that does not import the prohibited pending backend migrations, or explicitly resolves that scope conflict.
6. Open the integration→vscode Draft PR only after phases 1 and 2, and verify clean mergeability plus all required checks.
7. Complete the full remote branch inventory and compare any remaining CAT-02/pricing/barcode/quantity/print/Web Serial branches before final readiness declaration.


## Addendum — targeted remote-branch inventory

The connector's branch search was run for `cat02`, `sales`, `unit`, `barcode`, `variant`, `pricing`, `print` and `web-serial`. This is a targeted inventory, not a literal local `git for-each-ref refs/remotes/origin` dump; the GitHub search endpoint paginates and does not provide the requested local ref command.

| Remote branch | Compare against integration | Classification / disposition |
|---|---|---|
| `cat02/p2-variants-barcode-quantity` | 114 ahead / 63 behind | Historical P2 branch with overlapping CAT-02 files; later P23 and completion PRs are merged. Do not merge this stale divergent branch. |
| `feat/cat02-variants-barcodes-shell` | 164 ahead / 73 behind | Historical barcode/variants shell. Scan-related files (`barcode_scan_cubit.dart`, `barcode_scan_bar.dart`, `barcode_variant_entry_row.dart`) and unit policy/suggestion code are present in current integration. No verified missing scan/unit function; no automatic merge. |
| `feat/cat02-variants-barcodes-ux` | 0 ahead / 2344 behind | Branch tip is behind integration; superseded. |
| `merge/cat02-barcode-matrix-vscode` | 7 ahead / 2484 behind | Experimental matrix changes; reject under D1/D9. |
| `merge/cat02-barcode-matrix-vscode-followup` | 0 ahead / 2478 behind | Superseded/behind; no unique commits to import. |
| `feat/cat02-barcode-matrix-preview` | 22 ahead / 2524 behind | Experimental matrix branch; reject under D1/D9. |
| `feat/core-print-barcode-labels` | 0 ahead / 1214 behind | Print label work is already in the integration history through #218/#219; branch is behind. |
| `feat/core-scan-barcode-input` | 0 ahead / 1212 behind | Scan foundation is already in integration history; branch is behind. |
| `integration/print-pipeline-barcode-trial` | 3 ahead / 17 behind | Only report files differ in compare (`PRINT_CORE_REPORT.md`, `PRINT_TRIAL_MERGE_REPORT.md)); no identified missing source behavior. |
| `integration/cat02-web-serial` | 6 ahead / 10 behind | Earlier sync candidate with Web Serial plus overlapping CAT-02 files; superseded by current `trial/web-serial` as the authoritative source of its 39 commits. |
| `feat/cat02-sales-units-reorg` | 0 ahead / 187 behind | Superseded/behind; PR #202 work is represented in later integration history. |
| `work/cat02-sales-units-continuation` | 162 ahead / 397 behind | Divergent #204 continuation; retain the owner-review candidate list above; do not merge. |
| `feat/cat02-su-a` | 0 ahead / 586 behind | Superseded/behind. |
| `feat/cat02-su-b` | 0 ahead / 609 behind | Superseded/behind. |
| `feat/cat02-su-b-v19` | 0 ahead / 586 behind | Superseded/behind. |
| `cat02/p23-integrated` | 248 ahead / 63 behind at current branch tip | PR #220's merged head SHA `830d61081884dc6118402010ea843fa2548553f9` is the recorded merged P23 source; current branch tip has since diverged and must not be re-merged wholesale. |
| `feat/product-variants-p7` | 0 ahead / 2486 behind | Superseded/behind. |
| `fix/core-print-scan-followups` | 0 ahead / 956 behind | Superseded/behind. |
| `integration/core-scan-print-vscode` | 0 ahead / 1110 behind | Superseded/behind. |
| `sync/integration-into-web-serial` | 13 ahead of trial / 10 behind integration | Existing PR #228 preparation branch is the reverse direction; do not use as the requested trial→integration PR. |

### Merged PR checkpoints confirmed

- #220 merged P2+P3 into integration (merge commit `7f20542b81dc102f042726d9a521de5960b48b3c`).
- #223 merged CAT-02 completion (merge commit `1d7d5fc22333912d7f5a93f392b1b005f57095ea`).
- #225 merged the hidden-selection rename regression coverage (merge commit `af0bab120754ec3c0b04e7f6cf6c2c6a3428c94e`).
- #218 merged print-core foundation (merge commit `b726b17921fe5f64e53f10f30b6f05ee94346423`).
- #219 merged print migration and produced the inspected integration baseline `67625877a14c041525710703dba5b9f786d054ec`.

No old branch listed above was merged or modified during this run.


## Addendum — execution attempt and hard stop (16 Dec 2026)

### Updated environment and ref verification

- The container has the Git executable (git 2.47.3), but no repository checkout, no gh, no Flutter/Dart SDK, and outbound DNS/network access to github.com is unavailable. `git ls-remote https://github.com/AhmadKabawa/my_accounting_software.git ...` failed with: `Could not resolve host: github.com`. Therefore method 1 cannot fetch or perform a local merge in this environment.
- GitHub repository access is available through the connector with push/admin permissions. The current refs were re-read:
  - integration: `67625877a14c041525710703dba5b9f786d054ec` (still the pinned baseline).
  - trial: `657f5bde610d318ccdac39a986fb9f0971479123`.
  - vscode: `ba277183de8bcad965c4336c77c73d6d76b676cb` (not the older SHA in the previous audit; re-check the full comparison before any merge).
  - sync/web-serial-into-integration: `d69b662452442a76029a0fb8956c4dd46de9e5fd`.
- The repository allows merge commits and the connected GitHub account has push permission.
- The current flutter-ci.yml on integration still runs Analyze, all five test shards and CI gate. The trial copy adds a push trigger for trial/web-serial; the intended merged workflow must additionally retain push for trial/web-serial and PR triggers to integration, vscode and trial without dropping any job.

### PR #228 disposition

- Added a comment explaining that #228 is the reverse direction and must not substitute for trial → integration.
- Closed PR #228 without merging. URL: https://github.com/AhmadKabawa/my_accounting_software/pull/228. State: closed; merged: false.

### Method selection and stop decision

1. **Method 1 (local Git): unavailable.** Git exists, but no checkout and network resolution is blocked; no fetch/merge/push can be performed locally. Flutter/Dart are absent.
2. **Method 2 (Actions workspace): not safely executable with the exposed controls in this session.** The connector can create/update repository files and read Actions runs/logs, but exposes no Actions workflow-dispatch or workflow-run creation operation. A temporary workflow committed via an API token may or may not trigger a push run depending on token semantics; relying on that uncertain side effect would not satisfy the requested controlled workflow execution. No temporary workflow was added.
3. **Method 3 (Git Data API): primitives exist, but no merge tree was constructed.** The API exposes read access to commit/tree objects and create-tree/create-commit operations. However, the task requires a real three-way merged tree with reviewed resolutions for shared print/CAT-02 files, generated lockfile/registrants from Flutter, and preservation of both histories. Creating a tree by taking one side wholesale or copying path blobs would be a content-copy merge, not a trustworthy three-way merge. No such commit was created.

The hard stop is therefore the absence of an executable, verifiable merge workspace for the conflict-heavy Dart merge and no reliable way to invoke a temporary Actions workspace from the available connector. No merge PR was opened, no source branch was altered, no shared branch was advanced, and no CI claim is made. The sync/web-serial-into-integration branch remains a documentation scaffold only.

### Historical Phase 2 scope correction (superseded)

An earlier interpretation authorized importing vscode backend documentation and pending migrations verbatim. The current task instruction explicitly says not to do backend or migrations and leaves D3/D8 to the owner, so that authorization is superseded. Do not import the vscode-only backend/migration files into integration.

### Current completion state

- Phase 1 trial → integration: not merged; 39 trial-only commits are not yet ancestors of integration.
- Phase 2 vscode → integration: not merged; vscode unique documentation/migration artifacts have not been imported.
- Phase 3 integration → vscode: not started; backup branch not created; no PR opened; vscode not modified.
- Baseline CI run #49917616339 remains historical evidence only and does not validate any new merge head.
- No parity checklist status was changed. No files outside this P6 log and the PR #228 conversation were modified by this attempt.

## Execution resumed — Phase 1 local merge

The prior hard-stop above applied to the earlier GitHub-only environment. In the resumed workspace, a local checkout, network access, and Flutter 3.38.1 are available. The following actions supersede that execution blocker; they do not change the prohibition on backend or migration work.

- Fetched all remotes with `git fetch --all --prune`.
- Confirmed `sync/web-serial-into-integration` is based on the integration branch. `origin/trial/web-serial` is 39 commits ahead and 10 behind integration; the 39 trial-only commits are not yet ancestors of integration.
- The staged `pubspec.lock` update contained only the three serial-related packages and exactly matched the trial lockfile. Preserved it in a named stash before starting the merge rather than discarding it. Flutter 3.38.1 `flutter pub get` then resolved the merged manifest successfully and generated plugin registrants; no package version was manually inserted.
- Started `git merge --no-ff --no-commit origin/trial/web-serial` on the sync branch. Four file conflicts were resolved as follows:

| Conflict file | Resolution |
|---|---|
| `docs/archive/reports/CAT-02_progress/p4_merge_and_finish.md` | Kept the trial revision, which supersedes stale pre-merge statements with the verified PR #222 merge and successful trial-branch CI record. |
| `docs/archive/reports/PRINT_TRIAL_MERGE_REPORT.md` | Kept integration's P5 consolidation addendum so the historical report points readers to the current P5 merge/CI record. |
| `lib/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart` | Kept the integration version; `priceCardsRoll` is already present once, and the trial-side conflict was a duplicate declaration, not a distinct CAT-02 key. |
| `test/features/catalog/products/details/variants/variants_color_rename_widget_test.dart` | Kept integration's CAT-02 version, including the hidden-selected-row regression and its view-controller fixture setup; trial had no distinct test behavior to add. |

- Non-conflicting Web Serial transports, print resolver/profile/encoder changes, print exports and DI registration were merged from trial alongside integration's CAT-02 state. The workflow retains all prior triggers and adds the trial push branch; its PR trigger remains unfiltered, and Analyze, all five test shards and CI gate are unchanged.
- `flutter pub get` completed successfully on Flutter 3.38.1. The generated serial plugin registrations are present for Linux, macOS and Windows. `git diff --cached --check` passes and no unmerged index entries remain.
- At the time of this phase-1 update, the merge commit was on the sync branch and PR #229 was open. Its first run was superseded after the documentation correction below.
- Created PR #229 from `sync/web-serial-into-integration` to `integration/pricing-ui-cat02-sales-units`; its first head was `0e7afd6cd060a0f5db2bfcb02b028d655915a932` (run `49933934320`, later cancelled after the head changed).
- Review found that the imported ESC/POS encoder comment claimed the cutter sequence was verified on a named physical printer, while the trial and print reports explicitly say no physical output was tested. Corrected the comment to describe the ESC/POS feed-and-cut command without claiming hardware validation; the emitted bytes are unchanged.

## Execution update — phase 1 checks and phase 2 scope gate

### Phase 1 latest head

- Latest PR #229 head before this log update: `e6b6cecf8beb7bfbd206c0f93e3b44c4937d44da`.
- Actions run [#49934600742](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/49934600742) completed successfully on that head: Analyze, shards 0–4, and CI gate all passed. Targeted test was skipped as designed because no target was requested. No failure logs applied; the earlier run #49933934320 was cancelled when the branch head changed.
- PR #229 reported `mergeable_state=clean` while its checks were running. It still needs its required checks re-run on the P6 log update and then must be merged with the merge-commit method only.
- Two-sided tree comparison after the merge commit showed no deleted paths from either source. Trial history is preserved as a parent: all 39 trial-only commits are ancestors of the merge commit. `pubspec.lock` matches the regenerated Flutter dependency resolution; all platform serial plugin registrants are present.

### Phase 2 — vscode merge blocked by current scope

The correct three-dot comparison from the integration baseline to `origin/vscode` shows one vscode-only commit, `ba277183de8bcad965c4336c77c73d6d76b676cb` (`CAT-02 backend integrity: atomic product save, variant options and usage checks (#211)`). Its unique tree delta is 25 files, all backend documentation or pending SQL migrations. Since the current task expressly prohibits backend/migration work, no `sync/vscode-into-integration` merge, phase-2 PR, or import was performed. This is a scope blocker, not a conflict-resolution choice; preserving the unique changes in integration would directly violate the instruction.

| vscode-only path | Decision |
|---|---|
| `docs/backend/BACKEND_REQUESTS.md` | Not imported; backend scope prohibited. |
| `docs/archive/reports/CAT-02_BACKEND_REPAIR_REPORT.md` | Not imported; backend scope prohibited. |
| `docs/backend/DATA_MODEL.md` | Not imported; backend scope prohibited. |
| `docs/backend/pending_migrations/15_cat02_variant_option_integrity_usage_status.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/15_cat02_variant_option_integrity_usage_status_tests.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/16_b57_atomic_full_save_acceptance_tests.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/16_fix_variant_option_integrity_trigger_dispatch.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/17_pricing_rules_backend_acceptance_tests.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/18_cat02_batch_barcode_owner_preflight.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/18_cat02_batch_barcode_owner_preflight_tests.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/19_b49_product_draft_atomic_acceptance_tests.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/20_restrict_variant_option_integrity_probe.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/20_variant_sku_suffix_reservation.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/20_variant_sku_suffix_reservation_tests.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/21_fix_variant_sku_reservation_name_resolution.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/21_guard_variant_deactivation.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/22_allow_trusted_variant_integrity_calls.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/22_variant_name_source.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/22_variant_name_source_tests.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/23_variant_sku_reservation_duplicate_bases.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/24_pricing_rule_json_price_list_name.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/25_pricing_rule_details_list_rpc.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/25_pricing_rule_details_list_rpc_tests.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/26_private_security_definer_pricing_and_sku_helpers.sql` | Not imported; migrations prohibited. |
| `docs/backend/pending_migrations/26_private_security_definer_pricing_and_sku_helpers_tests.sql` | Not imported; migrations prohibited. |

This leaves vscode's existing content untouched on the `vscode` branch, but means integration will not contain vscode's one unique commit. Do not describe the three requested phases as complete unless the scope instruction changes.
