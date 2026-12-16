# P6 — Web Serial trial synchronization

## Scope and safety boundary

- Source: `integration/pricing-ui-cat02-sales-units` at `67625877a14c041525710703dba5b9f786d054ec`.
- Target snapshot used to start the sync branch: `trial/web-serial` at `657f5bde610d318ccdac39a986fb9f0971479123`.
- Working branch: `sync/integration-into-web-serial`.
- The integration branch was treated as read-only. No commit, ref update, or file write was made to it.
- `trial/web-serial` remains the base of the working branch; no trial-only files were deleted.
- PR #227 was not used for conflict resolution and was not updated. Do not merge it.

## Method and limitation

The available GitHub operations in this execution environment do not provide a local shell, `git fetch`, a merge-conflict editor, or Flutter/pub commands. The sync branch was therefore prepared by applying the integration-side file contents for PR #227's changed-file set onto a branch created from the pinned trial head. This preserves all untouched trial files, including Web Serial transports, generated plugin registrants, the trial workflow and the `flutter_libserialport` dependency/lockfile.

This is a content-level resolution, not a locally executed `git merge --no-ff`. Do not describe the sync branch as containing integration's 10 commits as ancestors until a Git merge operation establishes that ancestry. The final PR must use GitHub's merge-commit method; CI and the resulting target tree must be checked before declaring completion.

## File decisions

The following files differed from the trial starting snapshot and were updated from the integration branch:

| File | Decision |
|---|---|
| `docs/design/specs/CAT-02_parity_checklist/barcode.md` | Use integration parity record. |
| `docs/design/specs/CAT-02_parity_checklist/price.md` | Use integration parity record; keep price-header dispatch test gap explicit. |
| `docs/design/specs/CAT-02_parity_checklist/variants.md` | Use integration D2/variant coverage record. |
| `docs/design/specs/CAT-02_progress/p4_merge_and_finish.md` | Use integration's final P4 verification history. |
| `docs/design/specs/CAT-02_progress/p5_consolidation.md` | Add integration's P5 consolidation record. |
| `docs/reports/PRINT_TRIAL_MERGE_REPORT.md` | Use integration's consolidated print report. |
| `lib/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart` | Use integration pricing localization keys. |
| `test/features/catalog/products/details/variants/variants_color_rename_widget_test.dart` | Use integration's full rename regression tests. |

The remaining paths in PR #227's 82-file change list had the same blob content on the trial-derived sync branch and integration at inspection time; no redundant write was made for those paths.

## Trial-only files deliberately retained

No integration-side replacement was applied to the trial-only Web Serial implementation or platform generated files. In particular, retain:

- `.github/workflows/flutter-ci.yml` (including trial branch CI trigger)
- `lib/app/core/platform/print/transport/web_serial/**`
- Web Serial print profile/encoder/DI changes under `lib/app/core/platform/print/**`
- `pubspec.yaml` and `pubspec.lock` with `flutter_libserialport`
- Linux, macOS and Windows generated plugin registrants
- `docs/reports/PRINT_WEB_SERIAL_TRIAL.md`
- Web Serial-specific tests

No dependency resolution was run in this environment; CI's `flutter pub get` remains the authoritative dependency check.

## D3 and D2 spot checks

- D3: `BarcodeFactoryDialog` contains no UI option to repeat a factory barcode. Duplicate handling resolves the local owner variant and displays its SKU through `barcodeOwnerSku`; remote duplicate ownership uses `lastDuplicateOwner?.sku`.
- D2 amended color rename: `VariantsSectionCubit.renameColor` preserves the color key/id/temp id and SKU code, trims the new display name, preserves manually named variants, regenerates only generated names, and does not change persisted SKU/barcode/price/identity fields. The color-rename widget regression test was included from integration.
- D3/D8 remain owner decisions; this sync does not change either decision.

## Validation still required

- Verify the PR diff against trial has additions/updates only and no deletion of trial-only files.
- Verify integration remains at the pinned SHA (or a pre-existing newer SHA) after the sync.
- Require Analyze, full-test shards 0–4, and CI gate on the resolved PR head.
- Merge with merge-commit method only after all required checks pass.
- Verify CI again on `trial/web-serial` after merge.
- Verify all 39 trial-only commits remain reachable from the target branch.
