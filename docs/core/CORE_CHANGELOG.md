# Core change log

Any new/changed/removed/deprecated Core API, shared behavior, layout/token or contract requires an entry **in the same change** as the implementation and affected documentation. Link to the actual source/tests and consumers; do not record planned components as existing. Review [Core map](../architecture/CORE_MAP.md), [usage](../architecture/CORE_USAGE.md), [test coverage](../architecture/CORE_TEST_COVERAGE.md) and the relevant [UI contract](../ui/screen_type_decision.md). Update only the relevant reference(s); explain why no doc update is needed if applicable.

## Entry template (one row per logical change)

| Date (YYYY-MM-DD) | Component/path | Type (new/change/remove/deprecate) | Reason | Affected screens/consumers | Doc update required? (Yes/No + links/reason) |
|---|---|---|---|---|---|
| YYYY-MM-DD | actual component | change | one-line reason | screen/routes | Yes — linked document(s) |

- [ ] Verify source and consumers before writing the log. Include migration/deprecation path and actual behavior.
- [ ] Update affected reference(s) and link them; documentation-only changes do not claim Core implementation changed.
- [ ] If shared behavior changes, add/update appropriate tests in that implementation task and state what verification was actually run.

## Log

The documentation policy update itself changed no Core code. The following entries start the foundation fixes.

| Date (YYYY-MM-DD) | Component/path | Type | Reason | Affected screens/consumers | Doc update required? |
|---|---|---|---|---|---|
| 2026-12-19 | AppComponentSize, AppFieldWidth | change/new | Exact semantic field and page-content caps; reuse existing spacing tokens | New form rows; future FormPageTemplate/settings/detail templates | Yes — [layout rules](../ui/layout_rules.md), [gaps](../ui/core_gaps.md) |
| 2026-12-19 | FormSection, FormFieldRow, FormFieldConstraint | new | Shared translated section header, responsive directional rows, consistent field gutters and width clamp | New editors; potential Banks, Costs, Brands/Colors (not migrated here) | Yes — [layout rules](../ui/layout_rules.md), [widget tests](../../test/core/presentation/widgets/form_layout_test.dart) |
| 2026-12-19 | AppTextField, AppDatePickerField, CoreEntityPickerField | change | Optional semantic fieldWidth without changing legacy call sites or behavior | Existing fields unchanged unless width requested; numeric amounts use AppTextField | Yes — [layout rules](../ui/layout_rules.md), [widget tests](../../test/core/presentation/widgets/form_layout_test.dart) |
| 2026-12-19 | AppButton, AppButtonGroup, form action size tokens | change/new | Cap label, preserve intentional tight parents, content-width directional group, wrap/gap | All AppButton consumers; no blanket forced resizing of explicit tight parents | Yes — [layout](../ui/layout_rules.md), [tests](../../test/core/presentation/widgets/form_action_bar_test.dart) |
| 2026-12-19 | FormPageTemplate, FormActionBar | change/new | Center 720 cap, standard gutter, fixed accessible cancel/save, mobile-only primary expansion, busy/permission | ForcePasswordChange, Org/PartyDetail/PartyRole, settings, printing and finance denied/loading routes; only duplicate horizontal padding and PartyRole page footer adjusted | Yes — [layout](../ui/layout_rules.md), [editor contract](../ui/editors.md), [tests](../../test/shell/app_page_templates_test.dart) |
| 2026-12-19 | ListPageTemplate legacy slots; app_page_templates.dart | deprecate/change | Keep legacy slots but annotate toolbar/stats/addAction replacements; split form/dashboard/list/error into parts, same imports/behavior | Shared list engine and existing compatibility callers | Yes — [list frame](../ui/list_page_template.md), [AGENTS map](../../AGENTS.md) |
| 2026-12-19 | EntityPickerSource, CoreEntityPickerField.fromSource, typed source registration | new/change | Unify options, query, filters, pagination and access policy without moving feature state into Core | Catalog template, Costs currency, banks/cashboxes/financial reference and shared currency pickers; compatibility constructor retained | Yes — [picker contract](../ui/entity_picker.md), [tests](../../test/core/presentation/widgets/entity_picker_source_test.dart) |
| 2026-12-19 | EntityEditor, EntityEditorConfig, CrudEditorDialog, AppFormDialog, FormPageTemplate | new/change | Extract reusable lifecycle from CRUD effects; preserve existing editor results, reset/clear, form layout and dialog footer; enable new page/dialog policy and busy route guard | Brands/Colors and existing CRUD editors; no independent editor migrated | Yes — [editor contract/plan](../ui/editors.md), [tests](../../test/core/presentation/widgets/entity_editor_test.dart) |
| 2026-12-19 | DetailPageTemplate, SettingsPageTemplate, AppPageSection, DashboardTemplate, WizardScaffold, AppPageBody, FormPageTemplate | new/change | Sectioned state frames, centered caps, controlled wizard validation and existing scroll ownership | Home dashboard cap; new templates for future migrations | Yes — [recipes](../ui/screen_type_decision.md), [layout](../ui/layout_rules.md), [widget tests](../../test/core/presentation/widgets/section_page_templates_test.dart) |
| 2026-12-19 | CrudCapabilities, CrudListScreen, CrudListConfig, ListToolbarConfig, FilterBar, ListPageTemplate | change | Independent search, refresh and stats opt-outs with ordinary defaults; preserve retry and actions; split config contexts | All list engines keep behavior unless opted out | Yes — [CRUD config](../ui/recipes/crud_engine_configuration.md), [list recipe](../ui/new_crud_feature_recipe.md) |
| 2026-12-19 | Core architecture enforcement | change | Registry and exact-file exceptions; list engine/direct editor guard, additional spacing checks | Existing list and editor roots; no UI change | Yes — [enforcement](../ui/enforcement.md), [registry](../ui/screen_registry.md), [exceptions](../ui/screen_exceptions.md) |
| 2026-12-19 | Core usage documentation | change | Split the long practical guide while maintaining index anchors, correct stale spacing/list/editor/picker guidance | All new Core consumers | Yes — [CORE_USAGE index](../architecture/CORE_USAGE.md), [layout](../ui/layout_rules.md) |
| 2026-12-19 | CoreEntityPickerField compatibility constructor | change | Normalize existing call sites into EntityPickerSource internally, including remaining currency, party, pricing and catalog reference fields; no new access or query behavior | Existing picker consumers, no UI migration | Yes — [picker contract](../ui/entity_picker.md) |
