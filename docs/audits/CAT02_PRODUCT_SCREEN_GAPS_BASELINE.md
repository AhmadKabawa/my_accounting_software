# CAT-02 Product Screen Gaps — baseline inventory

- Base: `vscode`
- Base SHA: `89dafcd15f368d028f73643e8822421f388b166a`
- Work branch: `fix/cat02-product-screen-gaps`
- Scope: read-only baseline for steps 0–9; no production code changed in this commit.
- Note: statuses below are based on source inspection at the base SHA. Each implementation step will update its own evidence in later commits.

| Area | Baseline finding | Present / already fixed | Action |
|---|---|---|---|
| Attribute definition loading | `product_attributes_section.dart` maps every row from `v_product_type_attribute_defs` into `AttributeDefinition` without separating `kind`; values are later filtered to `kind=attribute`. | Regression is present. | Step 1: separate attribute and option-set definitions, including type-change impact counting. |
| Product option sets | The current attribute editor uses an option picker for an attribute's `option_set_id`; it does not edit the product-level `product_option_values` relation. The save payload currently returns only `attributes`. | Product-level option-set editor is missing. | Step 1: load/save complete option-set values under B-57 replacement semantics. |
| Attribute DI | `attributes/di/attributes_di.dart` is only a minimal placeholder; the attributes Cubit directly depends on `IApiClient`. | Feature data/domain wiring is missing. | Step 1: add option-set repository/data-source wiring and register it. |
| Publish readiness | The publish action checks `snapshot.missingRequired.isEmpty`; review evaluator already models `blocking` and `unknown`, but snapshot has no `canPublish` gate. | Blocking/unknown states are not enforced by the button. | Step 2: add fail-closed readiness, visible reason, and preflight validation. |
| Missing-item navigation | Review missing-items card and evaluator exist; navigation-to-field behavior still requires implementation/verification against the mapper and anchor scheduler. | Not established as complete at baseline. | Step 2: add stable navigation targets for attributes and option sets. |
| Inactive variants | `product_barcodes_section.dart` filters loaded variants with `item.isActive`. | Inactive variants are excluded. | Step 3A: retain inactive variants read-only and exclude them from generation/payload. |
| Barcode matrix | Matrix binding and panel already exist and are used by the barcode block. | Matrix foundation exists. | Step 3A/7: verify list/matrix switching, list search, and matrix summary before changing UI. |
| SKU status labels | Existing variant UI labels `isSkuManual` as manual override; there is no distinct saved-but-not-manually-edited label in the inspected widgets. | Saved/generated/manual distinction is incomplete. | Step 3B: change presentation only; preserve `isSkuManual` and payload. |
| Protected variants | Variant model and existing UI contain protection handling. No backend usage contract was found in the inspected CAT-02 request history. | Existing protection behavior must be preserved. | Step 3C: document a backend RPC request only; do not infer unlockability. |
| Section data layers | The attributes, barcodes, descriptive, and images folders contain presentation code, while the corresponding DI/data/domain files are absent or placeholder-only in the baseline inventory. | The requested repository/data-source boundaries are incomplete. | Step 4: move REST/Storage access into feature data layers and register DI. |
| UI component modernization | Baseline source contains `ScreenEngine` in product navigation, `FilledButton`, several `ChoiceChip` controls, and `CircularProgressIndicator` in sizes. | Requested component migration is not complete. | Step 6: migrate only where the Core component contract fits without breaking navigation/layout. |
| Legacy picker cleanup | `lookup_single_picker.dart`, `lookup_multi_picker.dart`, and `category_selection_picker.dart` exist in the details picker widgets directory. | Legacy wrappers are present. | Step 8: search all consumers before deletion; retain `LookupSinglePickerField`. |
| Existing tests | Attribute-value, barcode, variants, publish evaluator, navigation, and architecture test suites exist in the repository. | Test foundations exist; their coverage of the requested regressions is not yet proven. | Add focused regression tests without deleting or weakening existing scenarios. |
| Backend contracts | B-57 full-save contract and B-62 server model-code generation are documented in the backend request log. | Existing backend contract work is documented; no database change is in scope. | Keep all page saves on B-57; do not add migrations or direct table writes. |

## Baseline verification notes

- The branch was created from the exact `vscode` head above.
- The full repository tree was inspected for CAT-02 detail files and `test/architecture/` files.
- This is not a claim that Flutter tests, analyzer, runtime behavior, REST/JWT, RLS, or Storage were executed. The task's verification gate is GitHub Actions.
- Remaining Step 0 checks (field-level validation/date picker, all Step 7 UX details, and all picker consumers) will be finalized while implementing the corresponding steps and recorded in the PR report.
