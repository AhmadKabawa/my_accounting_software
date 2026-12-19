# UI enforcement — existing gates and follow-up

Baseline: integration/v2-intake-print-picker-combined @ a1102228c81147c121d6473d231b204b2678b91f. Read test source before relying on a gate. These are current static checks, not a claim they were executed. Rules in [AGENTS](../../AGENTS.md), [layout](layout_rules.md), and [screen classification](screen_type_decision.md) may be stricter than the automated scope.

## Existing guard tests (actual paths)

| Test | Actual protection and limit |
|---|---|
| [ui_quality_gate_test.dart](../../test/architecture/ui_quality_gate_test.dart) | P-06: <=300 lines for non-generated feature Dart under /presentation/ in /pages/, /widgets/, /sections/, /dialogs/; on_boarding excluded. P-07 raw SnackBar/ScaffoldMessenger; P-08 hardcoded dash and selected tr/colon concatenation; P-09 AppButton within 25 lines of rowActionsBuilder; P-10 AppDataTable< or AppDataView< in /pages/ outside widgets/sections without ListPageTemplate(. Regex/paths are not a full AST guard. |
| [crud_screens_use_engine_test.dart](../../test/architecture/crud_screens_use_engine_test.dart) | <=250 lines for every feature *_list_config.dart; flag presentation file containing ListPageTemplate( but no CrudListScreen( (unchanged empty old exception set); self-checks. The registry gate below additionally detects direct AppDataView and named route files. |
| [no_magic_numbers_test.dart](../../test/architecture/no_magic_numbers_test.dart) | Features and core/presentation/widgets, excluding generated; visual size-like named args, Radius.circular, EdgeInsets and Size numeric literal regex. Zero permitted; design_system excluded; not every duration, color, positional or multiline expression. |
| [no_raw_ui_in_features_test.dart](../../test/architecture/no_raw_ui_in_features_test.dart) | Raw Icon/IconButton/TextFormField/TextButton/ElevatedButton/AppBar/TextStyle/Icons./Colors. except transparent, numeric EdgeInsets; on_boarding only exclusion. Not exhaustive for raw controls, typography or layouts. |
| [key_registry_test.dart](../../test/localization/key_registry_test.dart) | Unique keys; every enum implements AppKey registered; non-empty ar/en; matched {variables}; no @name; key regex section.name; MyDartLoader loads same values for ar/en. Does not statically reject all literal .tr or hardcoded UI text. |
| [legacy_lookup_wrapper_usage_test.dart](../../test/architecture/legacy_lookup_wrapper_usage_test.dart) | Rejects removed AppLookupPicker, LookupMultiPicker, LookupSinglePicker, CategorySelectionPicker, LookupFilterBar symbols/imports anywhere in lib. |
| [lookup_picker_template_guard_test.dart](../../test/architecture/lookup_picker_template_guard_test.dart) | No direct AppEntityPicker construction in features; catalog template must delegate through CoreEntityPickerField.fromSource. |
| [feature_imports_test.dart](../../test/architecture/feature_imports_test.dart), [catalog_details_boundaries_test.dart](../../test/architecture/catalog_details_boundaries_test.dart) | Feature dependency boundaries; inspect actual patterns for exception details. |
| [quick_create_initial_name_contract_test.dart](../../test/architecture/quick_create_initial_name_contract_test.dart) | Quick-create initialName contract. |
| [icon_tone_test.dart](../../test/architecture/icon_tone_test.dart), [sales_units_typography_test.dart](../../test/architecture/sales_units_typography_test.dart) | Targeted visual/typography conventions, not a complete layout audit. |

### tr rule vs gate

Use AppKey directly for AppText/AppButton; when a String is required use `CostsKeys.currency.tr(context: context)` (CostsScreen), or `CatalogUiKeys.resultsCount.tr(context: context, namedArgs: {'count': count.toString()})` (filter_bar_layout.part.dart) against a matching variable. Never use string-key `'costs.currency'.tr()`, or localized sentence + ': ' + value. Registry verifies translation data and P-08 detects only specific concatenation, not blanket raw-string tr. There is no standalone general tr-use checker found in test/architecture or test/localization on this baseline. Add one in follow-up; allow translated runtime data and typed AppKey calls.

## Original screen guard gaps (before step 7)

- The CRUD architecture test only walks /pages/ and requires a literal ListPageTemplate construction to trigger it. A page building only AppDataView, or delegating to a feature-owned custom wrapper, is invisible to that condition. Outside /pages/, even ListPageTemplate is invisible to it.
- P-10 catches a direct AppDataView<T>/AppDataTable<T> in /pages/ without ListPageTemplate( but misses files outside /pages/ and indirect composition. It does not prove CrudListScreen use.
- [CostsScreen](../../lib/app/features/costs/presentation/costs_screen.dart) and [CostsHistoryScreen](../../lib/app/features/costs/presentation/costs_history_screen.dart) are under presentation directly, use AppPageBody + AppDataView and bypass both list scans. [OrgScreen](../../lib/app/features/org/presentation/org_screen.dart) also outside pages uses FormPageTemplate and standalone hierarchy; classify before accepting exception.
- Finance Banks/Cashboxes/FinancialAccounts, Parties and PurchaseInvoices list pages **already** use CrudListScreen. Investigate independent editors, slots/actions, or document/hierarchy layout; do not falsely flag their list pages as independent.

## Existing component tests to consult, not modify here

- [crud_list_screen_test.dart](../../test/core/presentation/widgets/crud_list/crud_list_screen_test.dart), [crud_data_section_test.dart](../../test/core/presentation/widgets/crud_list/crud_data_section_test.dart), [crud_editor_dialog_test.dart](../../test/core/presentation/widgets/crud_editor/crud_editor_dialog_test.dart).
- [app_form_dialog_layout_test.dart](../../test/core/presentation/widgets/app_form_dialog_layout_test.dart), [list_page_template_test.dart](../../test/core/presentation/widgets/list_page_template_test.dart), [crud_list_screens_matrix_test.dart](../../test/features/catalog/crud_list_screens_matrix_test.dart). Run only per actual implementation task; visual review remains separate.

## Implemented screen and editor registry guard

- [Screen registry](screen_registry.md): all current presentation screen/page files and files constructing list engines/data views, including embedded product sections and shared finance routes. Register and classify new roots with a Brief. [Screen exceptions](screen_exceptions.md) records exact existing hierarchy/document/embedded scopes and dated known debt (including Costs, Costs History, Price Alerts and independent dialogs); remove retired rows.
- [screen_registry_test.dart](../../test/architecture/screen_registry_test.dart): enforces candidate registration, type/engine and direct view policy, no new direct AppFormDialog, exact current numeric spacing findings, positive/negative checks. The original list-config cap/engine gate remains; its scan now includes presentation outside /pages/. [entity_editor_contract_test.dart](../../test/architecture/entity_editor_contract_test.dart) checks CRUD adapter and Brands/Colors.
- The global size/token/translation/legacy UI tests remain unchanged. The new spacing gate covers registered routes and embedded list roots including `spacing`/`runSpacing`/`gap`; frozen exact existing findings are listed, not blanket exempted. Static pattern matching is not an AST or route-resolution proof; new route wrappers must register even if their filename and constructor pattern are not detected.

## Follow-up guard tasks (remaining)

1. Resolve routes and delegated wrappers from the composition root rather than filename patterns alone.
2. Migrate known debts and remove exception rows. Confirm actual UI equivalence and QuickCreate launcher uniqueness.
3. Detect legacy components/slots/direct raw controls and raw string tr outside approved contexts; include nonvisual translations, generated/test exceptions and compatibility uses explicitly. Mark deprecated APIs only after consumer review.
4. Extend token/sidebar-layout gates where feasible (duration, hardcoded widths, colors, button expansion/row actions outside /pages/) and keep negative/positive self-checks. Review actual runtime visual behavior rather than claiming a regex enforces design.
5. Enforce Brief completeness and changelog/doc updates for changed Core; enforce Markdown size if agreed separately. No current Markdown line-limit guard identified.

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

The guards above were expanded in foundation step 7; visual and backend verification remain separate.
