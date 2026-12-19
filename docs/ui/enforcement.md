# UI enforcement — existing gates and follow-up

Baseline: integration/v2-intake-print-picker-combined @ a1102228c81147c121d6473d231b204b2678b91f. Read test source before relying on a gate. These are current static checks, not a claim they were executed. Rules in [AGENTS](../../AGENTS.md), [layout](layout_rules.md), and [screen classification](screen_type_decision.md) may be stricter than the automated scope.

## Existing guard tests (actual paths)

| Test | Actual protection and limit |
|---|---|
| [ui_quality_gate_test.dart](../../test/architecture/ui_quality_gate_test.dart) | P-06: <=300 lines for non-generated feature Dart under /presentation/ in /pages/, /widgets/, /sections/, /dialogs/; on_boarding excluded. P-07 raw SnackBar/ScaffoldMessenger; P-08 hardcoded dash and selected tr/colon concatenation; P-09 AppButton within 25 lines of rowActionsBuilder; P-10 AppDataTable< or AppDataView< in /pages/ outside widgets/sections without ListPageTemplate(. Regex/paths are not a full AST guard. |
| [crud_screens_use_engine_test.dart](../../test/architecture/crud_screens_use_engine_test.dart) | <=250 lines for every feature *_list_config.dart; flag page containing ListPageTemplate( but no CrudListScreen( unless explicit exception (currently empty). Self-checks for size and template. |
| [no_magic_numbers_test.dart](../../test/architecture/no_magic_numbers_test.dart) | Features and core/presentation/widgets, excluding generated; visual size-like named args, Radius.circular, EdgeInsets and Size numeric literal regex. Zero permitted; design_system excluded; not every duration, color, positional or multiline expression. |
| [no_raw_ui_in_features_test.dart](../../test/architecture/no_raw_ui_in_features_test.dart) | Raw Icon/IconButton/TextFormField/TextButton/ElevatedButton/AppBar/TextStyle/Icons./Colors. except transparent, numeric EdgeInsets; on_boarding only exclusion. Not exhaustive for raw controls, typography or layouts. |
| [key_registry_test.dart](../../test/localization/key_registry_test.dart) | Unique keys; every enum implements AppKey registered; non-empty ar/en; matched {variables}; no @name; key regex section.name; MyDartLoader loads same values for ar/en. Does not statically reject all literal .tr or hardcoded UI text. |
| [legacy_lookup_wrapper_usage_test.dart](../../test/architecture/legacy_lookup_wrapper_usage_test.dart) | Rejects removed AppLookupPicker, LookupMultiPicker, LookupSinglePicker, CategorySelectionPicker, LookupFilterBar symbols/imports anywhere in lib. |
| [lookup_picker_template_guard_test.dart](../../test/architecture/lookup_picker_template_guard_test.dart) | Only catalog template file may directly use AppEntityPicker< in features; CoreEntityPickerField wrapper lives in Core and is outside scope. |
| [feature_imports_test.dart](../../test/architecture/feature_imports_test.dart), [catalog_details_boundaries_test.dart](../../test/architecture/catalog_details_boundaries_test.dart) | Feature dependency boundaries; inspect actual patterns for exception details. |
| [quick_create_initial_name_contract_test.dart](../../test/architecture/quick_create_initial_name_contract_test.dart) | Quick-create initialName contract. |
| [icon_tone_test.dart](../../test/architecture/icon_tone_test.dart), [sales_units_typography_test.dart](../../test/architecture/sales_units_typography_test.dart) | Targeted visual/typography conventions, not a complete layout audit. |

### tr rule vs gate

Use AppKey directly for AppText/AppButton; when a String is required use `CostsKeys.currency.tr(context: context)` (CostsScreen), or `CatalogUiKeys.resultsCount.tr(context: context, namedArgs: {'count': count.toString()})` (filter_bar_layout.part.dart) against a matching variable. Never use string-key `'costs.currency'.tr()`, or localized sentence + ': ' + value. Registry verifies translation data and P-08 detects only specific concatenation, not blanket raw-string tr. There is no standalone general tr-use checker found in test/architecture or test/localization on this baseline. Add one in follow-up; allow translated runtime data and typed AppKey calls.

## Confirmed screen guard gap

- The CRUD architecture test only walks /pages/ and requires a literal ListPageTemplate construction to trigger it. A page building only AppDataView, or delegating to a feature-owned custom wrapper, is invisible to that condition. Outside /pages/, even ListPageTemplate is invisible to it.
- P-10 catches a direct AppDataView<T>/AppDataTable<T> in /pages/ without ListPageTemplate( but misses files outside /pages/ and indirect composition. It does not prove CrudListScreen use.
- [CostsScreen](../../lib/app/features/costs/presentation/costs_screen.dart) and [CostsHistoryScreen](../../lib/app/features/costs/presentation/costs_history_screen.dart) are under presentation directly, use AppPageBody + AppDataView and bypass both list scans. [OrgScreen](../../lib/app/features/org/presentation/org_screen.dart) also outside pages uses FormPageTemplate and standalone hierarchy; classify before accepting exception.
- Finance Banks/Cashboxes/FinancialAccounts, Parties and PurchaseInvoices list pages **already** use CrudListScreen. Investigate independent editors, slots/actions, or document/hierarchy layout; do not falsely flag their list pages as independent.

## Existing component tests to consult, not modify here

- [crud_list_screen_test.dart](../../test/core/presentation/widgets/crud_list/crud_list_screen_test.dart), [crud_data_section_test.dart](../../test/core/presentation/widgets/crud_list/crud_data_section_test.dart), [crud_editor_dialog_test.dart](../../test/core/presentation/widgets/crud_editor/crud_editor_dialog_test.dart).
- [app_form_dialog_layout_test.dart](../../test/core/presentation/widgets/app_form_dialog_layout_test.dart), [list_page_template_test.dart](../../test/core/presentation/widgets/list_page_template_test.dart), [crud_list_screens_matrix_test.dart](../../test/features/catalog/crud_list_screens_matrix_test.dart). Run only per actual implementation task; visual review remains separate.

## Follow-up guard tasks (not implemented)

1. Inventory every routable screen/sublist including direct presentation files, part files and indirect wrappers. Registry record: file, route, type, Brief path, owner; fail on unregistered list. Do not rely on filename or generic spelling alone.
2. Require CrudListScreen for conventional CRUD and flat read-only lists, regardless of directory. Enforce delegation and prohibit direct ListPageTemplate/AppDataView as page root; distinguish legitimate embedded views.
3. Create reviewed exceptions manifest (not an unchecked path set): path, type, Brief, reason, owner, verification and expiry/revisit. Only hierarchy/composite sections satisfying policy; reject stale/unknown exceptions.
4. Detect base-entity add/edit/duplicate/quick-create that do not use shared editor contract; separate approved composite routes. Check central launcher and lifecycle; prevent duplicate editors.
5. Detect legacy components/slots/direct raw controls and raw string tr outside approved contexts; include nonvisual translations, generated/test exceptions and compatibility uses explicitly. Mark deprecated APIs only after consumer review.
6. Extend token/sidebar-layout gates where feasible (duration, hardcoded widths, colors, button expansion/row actions outside /pages/) and keep negative/positive self-checks. Review actual runtime visual behavior rather than claiming a regex enforces design.
7. Enforce Brief completeness and changelog/doc updates for changed Core; enforce Markdown size if agreed separately. No current Markdown line-limit guard identified.

## Documentation discrepancies observed

| Older source / claim | Actual baseline / action |
|---|---|
| KNOWN_PITFALLS P-06, SCREEN_BUILD_PLAYBOOK, crud_engine_analysis: 250 presentation lines | 300 including dialogs, while configs remain 250; active short guidance corrected, historical reports remain historical |
| Playbook lists direct ListPageTemplate for lists | Engine now required, even read-only; use new decision tree |
| CORE_USAGE list padding refers to AppGrid.margin | AppPageBody currently uses AppSpacing.md; use layout rules and source; large CORE_USAGE is not rewritten here |
| ListPageTemplate docs / old CRUD recipe describe AppFilterBar or legacy slots | Current class FilterBar; preferred engine slots; compatibility not default |
| CAT-05 Costs spec calls for CrudEditorDialog | CostEditor actually uses AppFormDialog and list standalone; migration debt, not a new reference |
| V2 finance specs allow AppFormDialog small forms | Actual independently owned editor lifecycle; use new editor contract going forward; separate migration |
| Older entity picker reports describe AppLookupPicker wrappers still used | Removed symbols guarded by legacy_lookup_wrapper_usage_test; new general CoreEntityPickerField and catalog template boundaries |
| Duplicate seed exists in Brands/Colors, old recipe implies availability | Both config flags duplicate:false; seed isn't proof of enabled action |

No Dart or tests were changed in the policy update.
