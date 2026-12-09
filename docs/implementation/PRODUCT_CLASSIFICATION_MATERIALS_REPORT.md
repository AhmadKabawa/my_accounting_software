# P9 — Product classification and materials implementation report

## Execution metadata

- Repository: `AhmadKabawa/my_accounting_software`
- Base: `vscode` at branch creation (merge-base `cd53e28d90e8044d5fd9f99c3ac5d272c51a911b`); current PR base SHA `6c8e17d6d2c6becdaa7b8192772c6a3f8562f41d`
- Working branch: `feat/product-classification-materials`
- Target: `vscode`
- Pull request: [#136 Draft](https://github.com/AhmadKabawa/my_accounting_software/pull/136); no auto-merge.
- Final implementation-head CI: [Run 6214](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48213954108) — SUCCESS. Analyze, all five full-test shards, and the CI gate passed on `96fbd39c558ac072ab40db8101c431550a877711`.
- Implementation code SHA: `a0ea776616214015880a2544bda4d116ddc35b89`.
- No migration, lookup-owner change, shared picker change, or ProductDescriptionBlock change.
- Verification policy: `DONE` is reserved for items with green CI on the final PR head.

## Contract audit

All eight associations have existing lookup kinds/specs, QuickCreate handlers, product relation tables, and B-57 `descriptive` payload members. They are many-to-many product associations, not product columns.

| Kind | Selection | Product link table | B-57 member | Quick Add |
|---|---|---|---|---|
| ageGroups | multiple | `product_age_groups` | `age_groups` | `masterdata.manage` |
| seasons | multiple | `product_seasons` | `seasons` | `masterdata.manage` |
| collections | multiple | `product_collections` | `collections` | `masterdata.manage` |
| sports | multiple | `product_sports` | `sports` | `masterdata.manage` |
| tags | multiple | `product_tags` | `tags` | `masterdata.manage` |
| materials | multiple | `product_materials` | `materials` | `masterdata.manage` |
| fabricTypes | multiple | `product_fabrics` | `fabrics` | `masterdata.manage` |
| careInstructions | multiple | `product_care_instructions` | `care_instructions` | `masterdata.manage` |

Evidence: `docs/backend/DATA_MODEL.md` table definitions and §19.2 B-57 contract; `docs/backend/SUPABASE_API_INTEGRATION.md` §8.6 request shape; `LookupFieldSpecs.*`; `QuickAddCoordinator.quickCreateKindFor`; `QuickCreatePermissions.permissionFor`.

The existing `LookupFieldSpecs.*` default to single selection, while the product link tables are many-to-many. The descriptive consumer therefore adapts each existing spec with `copyWith(selectionMode: LookupFieldSelectionMode.multi)`. Shared picker/spec files remain unchanged.

## Material composition decision

The backend model explicitly defines:

- `product_materials.percentage numeric(8,4) NOT NULL`, constrained to `> 0 AND <= 100`.
- One optional primary material per product via the existing partial unique index.
- Deferred `check_materials_total()`; DATA_MODEL documents that the total is accepted as 0 or 100 and that an empty materials list is valid.
- `product_fabrics.is_primary` with an existing one-primary partial unique index.

The editor consequently requires each selected material to have a positive percentage and validates a 100% total when materials are selected. An empty material selection is valid. A primary material is optional; when selected, at most one can be primary. Fabric primary is optional and at most one can be primary. No percentage, primary, or 100% rule was inferred beyond the written schema contract.

## Implementation

- Added `ProductDescriptiveSection` under the descriptive owner. It loads all eight link tables, owns baseline/dirty state, validates the documented material constraints, emits one `descriptive` B-57 payload, advances baseline in `onSaved`, and restores it in `discard`.
- Added descriptive REST endpoint constants only for reading the existing product relation tables. Writes continue exclusively through the existing B-57 `SaveProductDefinitionUseCase`.
- Added a reusable descriptive editor that uses `LookupPickerField` for all eight lookups. It does not call `AppEntityPicker` directly or use raw dropdowns.
- Product editing is gated by the existing `catalog.manage` scope; Quick Add is gated separately by the server-backed `masterdata.manage` permission for all eight kinds.
- Added Arabic and English descriptive keys for material percentage and primary-selection controls.
- Preserved `ProductDescriptionBlock` byte-for-byte in `product_blocks.dart`.
- Updated the authorized composition root `lib/app/features/catalog/products/di/product_details_blocks_di.dart`.

### Registry identity note

The current ProductBlockRegistry already uses ID `01.3` for the existing `ProductDescriptionBlock`; the historical 14-block report records that implementation. The new classification editor is therefore registered as `01.8` rather than replacing or modifying `01.3`. The existing materials block remains `01.4`. The active registry now contains 15 entries; the original 14-entry inventory remains a baseline snapshot. The UI contract and field coverage docs are updated to explain this difference.

## Quick Add initial-name audit — out-of-scope request

The Core `QuickCreateLauncher.launch` contract accepts `initialName`, and the generic `ProductDetailsQuickAdd` path forwards the picker-entered name through `QuickAddCoordinator.add(initialName:)`.

The reference-color path is different: `ProductColorReferencePicker` receives the entered `name` in `AppEntityQuickAdd.onAdd`, but calls `ProductColorQuickAddCoordinator.add()` without it; that coordinator calls `launcher.launch(QuickCreateKind.color)` without `initialName`. The exact named `quick_create_initial_name_contract_test` file was not found. The equivalent contract test is present in `test/app/quick_create/app_quick_create_launcher_test.dart` under `quick-create handlers forward initial names`; it asserts that all `QuickCreateKind` handlers receive the supplied `initialName`. The Core launcher interface confirms the same contract.

**Required owner action, not performed:** update `lib/app/features/catalog/products/details/colors/presentation/sections/product_color_reference_picker.dart` and `lib/app/features/catalog/products/details/colors/presentation/quick_add/product_color_quick_add_coordinator.dart` to forward the entered name as `initialName`. Both paths are explicitly outside this task's ownership boundary, so no edits were made.

## Tests added

- `test/features/catalog/products/details/descriptive/product_descriptive_section_test.dart`: relation-table loading, eight-kind selection, B-57 payload, material percentage validation, saved baseline, discard, and unloaded-section dirty-state safety.
- `test/features/catalog/products/details/descriptive/product_descriptive_blocks_responsive_test.dart`: 390/768/1366 widths, RTL/LTR, light/dark, Arabic/English.

Required existing guards remain in scope for CI:
- `catalog_details_boundaries_test`
- `lookup_picker_template_guard_test`

## Status

| Item | Status | Evidence / remaining work |
|---|---|---|
| Eight relation contracts and B-57 shape | DONE | Verified against checked-in backend docs and existing save implementation; no live REST/JWT acceptance is claimed. |
| Eight LookupPickerField consumers | DONE | Implemented using existing specs and multi-selection adapter; Run 6214 passed on final implementation head. |
| Quick Add permissions | DONE | Existing `masterdata.manage` mapping verified in code; Run 6214 passed on final implementation head. |
| ProductSection lifecycle | DONE | Unit tests for load, payload, validate, onSaved, discard passed in Run 6214. |
| Responsive and localization matrix | DONE | Widget matrix for widths, RTL/LTR, themes, and locales passed in Run 6214. |
| Architecture boundary and picker guards | DONE | Full test suite and CI gate passed in Run 6214. |
| Quick Add initial-name contract | PARTIAL | `test/app/quick_create/app_quick_create_launcher_test.dart` verifies `initialName` reaches handlers. Reference-color picker/coordinator still drop the name and require an out-of-scope owner change. |
| Flutter analyze / tests / CI | DONE | Run 6214 completed successfully on final implementation SHA `96fbd39c558ac072ab40db8101c431550a877711`: Analyze, shards 0/5 through 4/5, and CI gate all passed. Flutter was not run locally; verification is GitHub Actions. |

## Final verification

- Implementation code SHA: `a0ea776616214015880a2544bda4d116ddc35b89`.
- Registry expectation correction SHA: `96fbd39c558ac072ab40db8101c431550a877711`.
- Final implementation-head CI: [Run 6214](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48213954108) — **SUCCESS**.
- Passed jobs: Analyze; Full tests (shard 0/5); Full tests (shard 1/5); Full tests (shard 2/5); Full tests (shard 3/5); Full tests (shard 4/5); CI gate.
- Targeted test job was skipped by workflow configuration because the full test shards ran. The relevant architecture and picker guard tests are included in the full test suite.
- This report update is documentation-only. It will create a new PR head and GitHub will run CI again for that report commit; the successful Run 6214 remains the verification evidence for the implementation SHA above.
- No local Flutter SDK was available; no local `flutter analyze` or `flutter test` is claimed.
- PR remains Draft and is not merged.


## Base-branch movement

After this branch was created, `vscode` advanced to `6c8e17d6d2c6becdaa7b8192772c6a3f8562f41d` through PR #134. The compare from merge-base `cd53e28d90e8044d5fd9f99c3ac5d272c51a911b` shows three files changed on `vscode` and twelve different files changed on this feature branch; there is no overlapping changed path in that comparison. The PR is open against the latest `vscode`; GitHub initially reported `mergeable=false` while calculating mergeability. No merge or forced ref update was attempted.
