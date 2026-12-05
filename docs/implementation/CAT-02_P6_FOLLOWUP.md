# CAT-02 P6 — follow-up remediation

**Base:** `vscode`  
**Work branch:** `fix/cat02-p6-preview-route-p5-ci-vscode`  
**Status:** Implemented on the work branch; GitHub Actions verification pending. Not merged into `vscode`.

## Gaps found on the current `vscode` base

1. The sizes owner did not publish the required `SizesPreviewSlice` or R10 step 4 status.
2. The sizes owner did not subscribe to the latest `IdentityPreviewSlice` / `VariantsPreviewSlice`; a sizes tab opened later could miss earlier identity state, and later variant changes were not reflected in the removal guard.
3. The UI-02 current-versus-proposed panel was absent. The existing state had suggested group IDs but no explicit comparison, pending additions, or confirmation action.
4. The CAT-07 management session/result contract and route already existed, and the size creation callbacks already returned created IDs. However, the systems → groups → sizes list transitions used `context.go` even when a management session was active. That could replace the pushed product-details page instead of keeping its dirty draft mounted.

## Remediation on this branch

- Added a page-scoped `ProductPreviewSnapshotStore` adapter owned by the shell runtime. It subscribes to the unchanged P1 broadcast-only `ProductPreviewHub` before any block opens, retains typed latest slices, and forwards subsequent publications to lazy sections.
- P6 now overlays the latest identity snapshot when it opens. If the product type changes while P6 is mounted, it requests the corresponding `product_type_size_groups` links and ignores stale responses.
- P6 now publishes the documented size preview payload and R10 step 4 status after load and selection changes.
- P6 consumes variant size IDs from both persisted data and the latest variants preview. Removal of used sizes/groups is blocked and a localized explanation is visible.
- Added a searchable central-group picker and a selected-group card, with a localized empty state when no active groups exist. Suggested groups are ordered by `sort_order` then group name; other central groups use a stable name order. The UI-02 comparison panel is hidden on first load; it appears only after the identity basis changes while sizes are already selected and there are new suggested additions. Suggested groups and individual sizes remain pending until the user explicitly confirms them. No existing selection is removed or replaced.
- Session-aware CAT-07 navigation now uses `push` for systems → groups → sizes, preserving the product-details route and its dirty draft. Ordinary CAT-07 navigation without a session still uses `go`.
- Added Cubit and widget coverage for late identity snapshots, live identity changes, explicit proposal confirmation, variant protection, full payload/save lifecycle, session propagation, and the 360/600/900/1200 × RTL/LTR × light/dark size UI matrix with many groups and long size codes.

## Files changed

- `lib/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart`
- `lib/app/features/catalog/products/details/shell/presentation/runtime/product_details_runtime.dart`
- `lib/app/features/catalog/products/details/shell/presentation/pages/product_details_page.dart`
- `lib/app/features/catalog/products/details/sizes/domain/sizes_repository.dart`
- `lib/app/features/catalog/products/details/sizes/data/sizes_remote_data_source.dart`
- `lib/app/features/catalog/products/details/sizes/data/sizes_remote_data_source_impl.dart`
- `lib/app/features/catalog/products/details/sizes/data/sizes_repository_impl.dart`
- `lib/app/features/catalog/products/details/sizes/presentation/cubit/sizes_section_cubit.dart`
- `lib/app/features/catalog/products/details/sizes/presentation/localization/sizes_keys.dart`
- `lib/app/features/catalog/products/details/sizes/presentation/sections/product_blocks.dart`
- `lib/app/features/catalog/products/details/sizes/presentation/sections/sizes_suggestion_comparison_panel.dart`
- `lib/app/features/catalog/products/details/sizes/presentation/sections/sizes_group_picker.dart`
- `lib/app/features/catalog/products/details/sizes/presentation/sections/sizes_selected_group_card.dart`
- `lib/app/features/catalog/products/details/sizes/presentation/sections/sizes_panel.dart`
- `lib/app/features/catalog/products/details/sizes/domain/size_suggestion_resolver.dart`
- `lib/app/features/catalog/size_systems/systems/presentation/size_systems_list_config.dart`
- `lib/app/features/catalog/size_systems/groups/presentation/size_groups_list_config.dart`
- `test/features/catalog/products/details/sizes/sizes_section_cubit_test.dart`
- `test/features/catalog/products/details/sizes/sizes_suggestion_comparison_panel_test.dart`
- `test/features/catalog/products/details/sizes/sizes_section_responsive_test.dart`
- `test/features/catalog/products/details/shared/product_preview_snapshot_store_test.dart`
- `test/features/catalog/products/details/sizes/size_suggestion_resolver_test.dart`
- `test/features/catalog/size_systems/size_systems_routes_test.dart`
- `docs/implementation/CAT-02_UI_CONTRACTS.md`

## Verification

- GitHub Actions: pending for this branch.
- Local Flutter/Dart: `NOT_VERIFIED` in this execution environment.
- Live REST/JWT and production RLS: `NOT_VERIFIED`; this work adds a read-only lookup request through the existing authenticated `IApiClient`, and does not claim a live backend acceptance test.
- The CAT-07 management route and result callback were already present on the base; the remediation changes only session-aware navigation behavior.

## Follow-up

Do not merge until format, analyze, and the complete Flutter test matrix are green. If CI identifies a source or test issue, fix it on this branch and rerun CI. No change has been pushed to `vscode`.
