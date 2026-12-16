# Variants tab — no-regression parity checklist

| Existing behavior (source inspection) | Planned shared location | Implemented | Tested |
|---|---|:---:|:---:|
| Add selected color/size/unit combination; detect duplicate and reactivate inactive row | Variants tab primary action adapter | ☐ | ☐ |
| Matrix generation and selection; preview generated count and existing/new/reactivated states | Variants tab generation slot | ☐ | ☐ |
| 200-combination guard and duplicate feedback | Variants generation state/dialog | ☐ | ☐ |
| Search by color, size, SKU, barcode | Shared toolbar search | ☐ | ☐ |
| Color, size, active/inactive, saved/draft, broken-reference filters | Shared query/filter strip | ☐ | ☐ |
| Sort color, size, SKU, status and drafts-first | Shared sort contract + variants sort spec | ☐ | ☐ |
| Table/cards/grid/matrix view behavior where supported | Fixed view-mode slot + variants content slot | ☐ | ☐ |
| Row identity: saved/draft state, swatch, color, size, unit | Fixed identity column | ☐ | ☐ |
| Variant display name editing and generated/manual distinction | Variant name cell + row-edit slot | ☐ | ☐ |
| SKU editing, generated preview and manual override | Variants SKU column/editor | ☐ | ☐ |
| Draft-only color replacement via `updateColor` | Variants editable cell; saved rows disabled | ☐ | ☐ |
| Draft-only size replacement | Variants editable cell; saved rows disabled | ☐ | ☐ |
| Unit update and generation-dialog default unit | Variants unit cell + generation slot | ☐ | ☐ |
| Set/clear default variant (one default only) | Variants row operation | ☐ | ☐ |
| Activate/deactivate; protected saved rows cannot deactivate | Variants row operation + server guard | ☐ | ☐ |
| Remove local draft; no saved-row delete action | Variants row operation | ☐ | ☐ |
| Selection across saved and draft rows; hidden selection count | Shared table selection + typed RowKey | ☐ | ☐ |
| Bulk activate/deactivate with protected rows skipped and reasons | Bulk-edit slot + executed/skipped summary | ☐ | ☐ |
| Saved row SKU/size/protection restrictions; product-color rename is the explicit D2 exception | Per-cell ControlState + product color owner | ☑ | ☑ (saved rename widget test verifies SKU, barcode and prices remain unchanged) |
| Product-wide color rename (saved + draft rows) | Variants color cell editor and homogeneous bulk-selection action | ☑ | ☑ (saved, draft and mixed saved/draft selection widget tests) |
| Color rename confirmation, count, display/print impact statement | Rename confirmation dialog for saved colors in row and homogeneous bulk rename flows | ☑ | ☑ (widget test asserts count and display/print warning) |
| Inline color-name validation: required and duplicate after trim/case-fold | Color rename field + ProductColorsCubit validator | ☑ | ☑ (empty, trim and case-fold duplicate assertions) |
| Manual variant names remain unchanged when color is renamed | VariantsSectionCubit rename operation | ☑ | ☑ |
| Automatic variant names regenerated after color rename | VariantsSectionCubit rename operation | ☑ | ☑ |
| Stale color/size reference and required option validation | Existing variants validation surface | ☐ | ☐ |
| “Edit from matrix” helper text and card attribute labels | Variants identity/editor presentation | ☐ | ☐ |
| Loading, empty, error, retry, permission-denied and dirty states | Shared stable table shell + tab state slot | ☐ | ☐ |

## Test inventory

- `variants_section_cubit_test.dart`: update key assertions, `updateColor`, add/reactivate and `_applyIdMaps` protection.
- `variant_matrix_panel_test.dart`: preserve matrix behavior and locked persisted combinations.
- `variant_row_card_attributes_test.dart` where present: preserve “edit from matrix” helper.
- `sales_units_tab_widgets_test.dart` / `sales_units_state_test.dart`: stable toolbar, tab switching and selection/filter retention.
- New rename tests: saved color confirmation/cancel, draft color rename, mixed-color disable reason, and hidden selected draft row combined with a saved row; existing Cubit tests cover duplicate/empty/overlong names and manual/generated variant names.


## P1 foundation checkpoint

| Foundation item | Implemented | Tested |
|---|:---:|:---:|
| Typed saved/draft RowKey and legacy-key parser | ☑ | ☑ |
| Selection-scope classification and cross-tab selection/filter retention | ☑ | ☑ |
| Draft-inclusive bulk activate/deactivate with protected skip reasons | ☑ | ☑ |
| Product-scoped saved/draft color rename and manual-name preservation | ☑ | ☑ |
| Saved-color confirmation and permanent warning in row editor | ☑ | ☐ |
| Shared variants table edit-cell callback for color rename | ☑ | ☐ |
| Actual variants body migrated to SalesUnitsTable with fixed identity column | ☑ | ☑ (responsive widget test) |
| Stable toolbar control slots and add-failure feedback | ☑ | ☐ |

## P1 / D2 implementation checkpoint

| Verified checkpoint | Implemented | Tested |
|---|:---:|:---:|
| Actual variants body uses the shared `SalesUnitsTable` adapter and fixed identity column | ☑ | ☑ (responsive widget test with saved and draft rows) |
| Saved and draft variants are represented by typed row keys; draft selection survives tab changes | ☑ | ☑ (foundation/controller tests) |
| Add-selected-variant action remains in the variants action slot and reports failure | ☑ | ☐ |
| Saved product-color rename is permitted with confirmation/warning; SKU, barcode, prices and IDs are not regenerated | ☑ | ☑ (saved rename widget test; row-editor-specific route remains separately pending) |
| Replacing a color with another color remains draft-only through `updateColor` | ☑ | ☑ (draft Cubit test) |

The old saved-color replacement action from section 8 is cancelled by amended D2 and must not be reintroduced. Remaining legacy parity rows above are not marked tested until their owner-specific regression tests run.
