# UI enforcement — guards and exceptions

Read the test source before relying on a gate. These are static checks, not a claim of CI success or visual parity. [AGENTS.md](../../AGENTS.md) is the human-readable rule source, with limits mirrored from [test constants](../../test/architecture/architecture_limits.dart).

The [screen data contract](screen_data_contract.md) is a Brief/pre-PR review obligation; coverage of the specific behavior comes from the relevant test, not the existence of the document.

## Existing guard tests (actual paths)

| Test | Actual protection and limit |
|---|---|
| [ui_quality_gate_test.dart](../../test/architecture/ui_quality_gate_test.dart) | P-06: AGENTS.md presentation limit for non-generated feature Dart under /presentation/ in /pages/, /widgets/, /sections/, /dialogs/; on_boarding excluded. P-07 raw SnackBar/ScaffoldMessenger; P-08 hardcoded dash and selected tr/colon concatenation; P-09 AppButton within 25 lines of rowActionsBuilder; P-10 uses the shared CRUD detector; no competing direct-template rule. |
| [crud_screens_use_engine_test.dart](../../test/architecture/crud_screens_use_engine_test.dart) | AGENTS.md list config limit for every feature *_list_config.dart; exact-file list and editor exceptions, deprecated component usage, stale/deleted record checks, and positive/negative self-checks. |
| [no_magic_numbers_test.dart](../../test/architecture/no_magic_numbers_test.dart) | Features and core/presentation/widgets, excluding generated; visual size-like named args, Radius.circular, EdgeInsets and Size numeric literal regex. Zero permitted; design_system excluded; not every duration, color, positional or multiline expression. |
| [no_raw_ui_in_features_test.dart](../../test/architecture/no_raw_ui_in_features_test.dart) | Raw Icon/IconButton/TextFormField/TextButton/ElevatedButton/AppBar/TextStyle/Icons./Colors. except transparent, numeric EdgeInsets; on_boarding only exclusion. Not exhaustive for raw controls, typography or layouts. |
| [key_registry_test.dart](../../test/localization/key_registry_test.dart) | Unique keys; every enum implements AppKey registered; non-empty ar/en; matched {variables}; no @name; key regex section.name; MyDartLoader loads same values for ar/en. Does not statically reject all literal .tr or hardcoded UI text. |
| [legacy_lookup_wrapper_usage_test.dart](../../test/architecture/legacy_lookup_wrapper_usage_test.dart) | Rejects removed AppLookupPicker, LookupMultiPicker, LookupSinglePicker, CategorySelectionPicker, LookupFilterBar symbols/imports anywhere in lib. |
| [lookup_picker_template_guard_test.dart](../../test/architecture/lookup_picker_template_guard_test.dart) | No direct AppEntityPicker construction in features; catalog template must delegate through CoreEntityPickerField.fromSource. |
| [feature_imports_test.dart](../../test/architecture/feature_imports_test.dart), [catalog_details_boundaries_test.dart](../../test/architecture/catalog_details_boundaries_test.dart) | Feature dependency boundaries; inspect actual patterns for exception details. |
| [layer_boundaries_test.dart](../../test/architecture/layer_boundaries_test.dart) | AST direct imports/exports/parts في طبقات Core/Feature المتداخلة وmarkers IApiClient/RPC في Presentation. exact baseline per file/target/count؛ CI يقارن baseline بقاعدة PR لمنع النمو. لا يحلل الأنواع transitive ولا كل JSON parsing. |
| [quick_create_initial_name_contract_test.dart](../../test/architecture/quick_create_initial_name_contract_test.dart) | Quick-create initialName contract. |
| [icon_tone_test.dart](../../test/architecture/icon_tone_test.dart), [sales_units_typography_test.dart](../../test/architecture/sales_units_typography_test.dart) | Targeted visual/typography conventions, not a complete layout audit. |

| [font_family_declared_test.dart](../../test/architecture/font_family_declared_test.dart) | Exact AppFontFamily identifiers in pubspec.yaml; rejects legacy IBM Plex display-name literals in fontFamily assignments. Not a browser glyph or network test. |
| [docs_consistency_test.dart](../../test/architecture/docs_consistency_test.dart) | Guidance limits from shared test constants; forbidden duplicate tool rules; existing internal links and conditional-reading table. |

## Classification and the shared CRUD gate

- [crud_detection.dart](../../test/architecture/crud_detection.dart) scans feature presentation files recursively, including routes outside pages, and catches direct list roots anywhere under features (including shared sales-unit tables). Direct AppDataView, AppDataTable, DataTable or ListPageTemplate without CrudListScreen triggers the gate. Named screens/pages also trigger for stable load-more, query/search and pagination callbacks; a wizard page change alone is not a list.
- [Screen registry](screen_registry.md) and [screen_registry_test.dart](../../test/architecture/screen_registry_test.dart) require every named screen and list root to be classified. Conventional lists use the engine; reviewed parent-scoped embedded lists are separately classified. Existing placement, list-config limits, spacing and registration checks remain.
- [crud_exceptions.dart](../../test/architecture/crud_exceptions.dart) is the only exception record source: exact path, typed classification (hierarchy, composite_document, read_only_log, temporary_debt), reason, addedOn and plannedFix for temporary debt. The list gate rejects new unregistered lists and stale exceptions; it also tests direct AppFormDialog usage and deprecated component imports/uses. Direct dialogs cannot bypass the shared editor lifecycle. Removed wrappers and raw controls retain their independent guards.
- PriceAlerts owns its pagination and retry. PurchaseInvoiceDetails is a composite document with a separate index. Embedded product tables are scoped to their parent records. Org branches and both warehouse scopes use the engine, with their editors on EntityEditor. Costs, Cost History, Banks, Cashboxes, FinancialAccounts, Parties and the purchase invoice index use the engine.
- To add a legitimate exception: classify the root in the Brief and registry, inspect the source, record its exact path/type/reason/date in the typed file, obtain review. New temporary debt is not an escape hatch. A migrated/deleted screen or editor must have its record removed. Do not weaken the detector to accommodate an unreviewed use.
- Deprecated component checks distinguish entity selection from permitted enum fields and fixed filter bars; legacy slots and raw controls are also guarded where stable patterns exist. Exact findings retire when the corresponding usage is removed.

## Existing component tests to consult, not modify here

- [crud_list_screen_test.dart](../../test/core/presentation/widgets/crud_list/crud_list_screen_test.dart), [crud_data_section_test.dart](../../test/core/presentation/widgets/crud_list/crud_data_section_test.dart), [crud_editor_dialog_test.dart](../../test/core/presentation/widgets/crud_editor/crud_editor_dialog_test.dart).
- [app_form_dialog_layout_test.dart](../../test/core/presentation/widgets/app_form_dialog_layout_test.dart), [list_page_template_test.dart](../../test/core/presentation/widgets/list_page_template_test.dart), [crud_list_screens_matrix_test.dart](../../test/features/catalog/crud_list_screens_matrix_test.dart). Run only per actual implementation task; visual review remains separate.

## Remaining limitations and follow-up

- Filename and constructor/callback regexes are fast, not AST or route-resolution proof. A new wrapper still needs registry classification; indirect route composition needs a future route-based check.
- Migrate the known debts in separate feature tasks. Do not change runtime UI to make this documentation/test task pass.
- Translation registry guards keys and arguments, not every raw literal/tr call. Follow the AGENTS.md translation rule and [LOCALIZATION](../architecture/LOCALIZATION.md); runtime data is not a hardcoded interface label.
- Token regexes are not exhaustive for duration, color, positional or multiline expressions. Test actual visual behavior separately; verify current Core APIs and permissions.
- The Markdown size gate covers live docs, with measured legacy oversized files frozen in [docs_size_baseline.dart](../../test/architecture/docs_size_baseline.dart); archive is historical. Large existing specifications are not truncated to fit; split and retire grandfathered entries when editing their content. Brief completeness and changelog enforcement are still review duties.
