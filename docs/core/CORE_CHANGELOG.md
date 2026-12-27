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

- 2026-12-27 — [AppIcons](../../lib/app/core/presentation/widgets/app_icon/app_icons.dart) adds backspace for the [cashier keypad](../../lib/app/features/pos/presentation/pos_payment_keypad.dart); PosLayout uses smaller spacing tokens with the 64 dp settlement target unchanged. Verification: [POS widget evidence](../../test/features/pos/pos_final_visual_evidence_test.dart).

- 2026-12-27 — AppScanInput supports optional query change/submit callbacks with async success-driven clearing, preserving legacy scanner-only Enter and camera behavior. [POS brief](../briefs/pos-handoff.md).

- 2026-12-27 — Cashier PosLayout uses a 420dp start basket pane rather than scaling to 40%; new cashier row and shift-form sizing tokens reserve 48dp and 560dp respectively. [Brief](../briefs/pos-handoff.md) · [Layout tests](../../test/core/presentation/widgets/pos_layout_test.dart).

- 2026-12-26 — Extend `PosLayout` with optional scan/cart headers and a 900px cashier breakpoint; wide mode reserves a 40/60 cart/catalog split and keeps settlement inside the cart pane, while compact mode keeps scan, cart and settlement in one flow. [POS brief](../briefs/pos-cashier.md) · [Layout source](../../lib/app/core/presentation/widgets/pos_layout/pos_layout.dart) · [Layout tests](../../test/core/presentation/widgets/pos_layout_test.dart).

- 2026-12-26 — Runtime receipt-role label templates with no fixed height are measured as a continuous roll by `PrintTemplateRenderer`; PDF uses the measured height and ESC/POS retains the shared page raster. Fixed-height labels and sheet validation are unchanged. Oversized rasters fail visibly rather than truncate. [Printing contract](../architecture/core_usage/printing_picker_documents.md) · [Roll test](../../test/core/platform/print/receipt_roll_test.dart) · [POS receipt](../../lib/app/features/pos/presentation/pos_receipt.dart) (physical printer not verified).

- 2026-12-26 — `PlatformCapabilities.supportsDesktopEditing` owns native desktop/web editor availability; `FilterBar` lets the complete search suffix wrap at its natural width instead of forcing it into the search-field width; `ListPageTemplate` retains its existing selection/extra-action ordering and slot contract. [B9 brief](../briefs/inventory-reorder-levels-b9.md) · [platform test](../../test/core/platform/platform_capabilities_test.dart) · [layout matrix](../../test/features/inventory/reorder_levels/reorder_layout_test.dart).

- 2026-12-26 — Add `PosLayout` and `AppComponentSize.posPay` for fixed cashier summary and 64dp settlement action. [POS brief](../briefs/pos-cashier.md) · [Layout test](../../test/core/presentation/widgets/pos_layout_test.dart).

- 2026-12-26 — Add `ProductLineDocumentAdapter.stockCountLine` to reuse the existing catalog ProductLine expansion chrome for B7 without cross-feature imports or combining unlike units. [Product-line contract](../ui/product_line.md).

- 2026-12-26 — `CoreEntityPickerField.optionContentBuilder` exposes the existing picker row rendering hook without replacing search, sorting or selection. [Picker contract](../ui/entity_picker.md).

- 2026-12-26 — `ListQueryStats` binds authorized count requests to `ListStatsBar.standard`, with fresh requests after scope changes and refresh. [Contract](../ui/screen_standard.md) · [Test](../../test/core/presentation/widgets/list_query_stats_test.dart).

- 2026-12-26 — `AppDateRangeField.openEnded` supports a start or end date on its own while keeping preset ranges and clearing. Consumers: payment vouchers. [Contract](../ui/screen_standard.md) · [Test](../../test/core/presentation/widgets/app_date_range_field_test.dart).

- 2026-12-25 — `AppFxRateField` shows the approved sides as always-visible chips instead of a popup; `FxRateInputFormatter` now groups thousands (parse controller text through `FxRateInputFormatter.ungroup`) and `AppFxRateBadge` shows grouped quotes. Consumers: exchange-rate editor and list, purchase invoice, cost editor. [Test](../../test/core/presentation/widgets/app_fx_rate_field_test.dart).
- 2026-12-25 — `AppFxRateBadge`, `FxRateOptions`, and `AppFxRateField` share quote formatting, approved-side choices, and inline manual entry across exchange rates, purchasing and costs. [Core map](../architecture/CORE_MAP.md) · [Test](../../test/core/presentation/widgets/app_fx_rate_field_test.dart).
- 2026-12-25 — `AppShellTopBar.displayCurrencyAction` hosts the shell-owned display currency button across layouts. [Shell usage](../architecture/core_usage/shell_auth_catalog.md) · [Test](../../test/features/system_settings/display_preferences_test.dart).

- 2026-12-25 — `AppMoneyDisplayBatch` loads server-resolved equivalents per collection for pricing, current cost and balance views. `AppMoneySecondary.approximate` distinguishes source money from converted equivalents. [Core map](../architecture/CORE_MAP.md).

- 2026-12-25 — `AppMoneyInput.amount` supports a currency selected by the surrounding form. Monetary entry accepts the Core density and submit callback in price panels and invoice drafts. [Core map](../architecture/CORE_MAP.md).

- 2026-12-25 — `PrintMoneyValue.rateAt` includes resolved source-rate time when formatting approximate prices for print. [Core map](../architecture/CORE_MAP.md).

- 2026-12-25 — `AppMoneyText` accepts an owner-resolved secondary value and display mode (hidden, tap tooltip or both); the widget does not calculate FX. [Core map](../architecture/CORE_MAP.md).

- 2026-12-25 — `AppMoneyInput` and `AppMoneyText` add controlled monetary entry and render resolved monetary values using AmountFormatter; no implicit conversion or persisted value changes. [Core map](../architecture/CORE_MAP.md).

- 2026-12-24 — `AppTextField.helperKey` adds localized, theme-styled helper text below a field, with a two-line cap; existing hint and validation behavior remain unchanged. [Field API](../../lib/app/core/presentation/widgets/app_text_field/app_text_field.dart) · [Style](../../lib/app/core/presentation/widgets/app_text_field/app_text_field_style.dart) · [Test](../../test/core/presentation/widgets/app_text_field_test.dart) · [Layout rules](../ui/layout_rules.md).

- 2026-12-25 — New `TaskStepHeader` and price-list/currency fields under `core/presentation/widgets/work_panel/`. `WorkPanelShell` numbers the scope, value and impact sections of editable panels; product-page task panels use the same headers, outline and draft badge. No save behavior changes. [Panel contract](../ui/work_panel.md).
- 2026-12-24 — `AppEntityPicker.singleLine` (default off, forwarded by `CoreEntityPickerField`) summarises a multi selection on one line. Used by the product pricing price-list filter. Not covered by a dedicated Core test. [Source](../../lib/app/core/presentation/widgets/app_entity_picker/app_entity_picker_field.dart).

- 2026-12-24 — `ProductControlCatalog` (`core/foundation/product_tasks/`) and `VariantChoiceField` (`core/presentation/widgets/app_chip_select/`) moved from `catalog/shared` so product details and quick edit share them without crossing the details boundary. Imports only; no behavior change. No other doc describes their paths. [Boundary test](../../test/architecture/catalog_details_boundaries_test.dart).

- 2026-12-24 — `ProductCostMeasure` carries the server-returned `currencyCode` through the cost-list adapter. No new data calls or currency conversion; all call sites and the remote contract test use the extended record. [Product-line contract](../ui/product_line.md) · [Test](../../test/features/costs/data/product_cost_list_remote_test.dart).

- 2026-12-24 — `AppDetailsPanel.outline` opts into a symmetric surface perimeter while preserving the legacy leading-only default. `WorkPanelShell` and product grid disclosure use it on phone and desktop; the close and footer remain Core controls. [Panel contract](../ui/work_panel.md) · [Test](../../test/core/presentation/widgets/app_details_panel_outline_test.dart).

- `AppBadge` scales its content down in a narrow cell instead of wrapping the label into stacked letters. [Badge](../../lib/app/core/presentation/widgets/app_badge/app_badge.dart) · [Test](../../test/core/presentation/widgets/app_badge_test.dart)

- The [product cost-line adapter](../../lib/app/core/foundation/product_line/product_cost_line_adapter.dart) lets the costs feature render authorized ranges and variant scopes using the catalog's product line. [Product-line contract](../ui/product_line.md)

- Removed the product visibility flags and pilot-role gate from `AppConfig` and the task bridge. Module permissions determine visibility across builds. [ADR 0011](../architecture/ADR/0011-product-work-panel.md) · [Deployment contract](../deployment/cloudflare-pages.md)
- `AccountingCostOperations.previewChange` accepts a currency for confirmed B-77 previews, whose result is in base currency. `ProductTaskLauncher.open` supports a read-only request for invoice context. [Cost contract](../backend/B77_B78_CONTRACT.md) · [Panel contract](../ui/work_panel.md)
- `WorkPanelShell` keeps its normal busy footer during an active write, even if a route close was requested. [Panel contract](../ui/work_panel.md)

- Print assets use the shared `ImagePickerPort` and `ImageUploadCubit`. File picker imports for images and JSON live under `core/platform/image_picker`.
- [`PrintImageAssetLoader.dimensionsOf`](../../lib/app/core/platform/print/template/print_image_asset_loader.dart) reads PNG, JPEG and WebP headers on web and native platforms. Asset decoding enforces image limits before creating a codec. [JSON contract](../printing/TEMPLATE_JSON.md) · [Chrome tests](../../test/browser/print_images_browser_test.dart)

- 2026-12-22 — Print codec 3 adds image sources, dividers and sections. The public image resolver accepts validated brand-logo references alongside template assets. The platform image picker bounds file reads, and the shared storage uploader can return relative object keys. [JSON contract](../printing/TEMPLATE_JSON.md)

The documentation policy update itself changed no Core code. The following entries start the foundation fixes.

| Date (YYYY-MM-DD) | Component/path | Type | Reason | Affected screens/consumers | Doc update required? |
|---|---|---|---|---|---|
| 2026-12-25 | AppMenuEntry.labelArgs | additive | Use dynamic entity names in localized split-create actions | CRUD split menus | Yes — [CRUD engine configuration](../ui/recipes/crud_engine_configuration.md) |
| 2026-12-25 | AppBatchedMoneyText.textType | additive | Style header amounts through the shared formatter and retain the saved-value path | Expense detail title card | Yes — [detail recipe](../ui/recipes/detail.md) |
| 2026-12-25 | EntityPickerSource.initialLocalSortId | additive | Reuse the existing sort and filter contract with an optional bounded-source initial sort and verified secondary text | AppEntityPicker and CoreEntityPickerField | Yes — [picker contract](../ui/entity_picker.md) |
| 2026-12-25 | AppBatchedMoneyText.resolved / AppMoneyInput | additive | Render immutable or owner-resolved equivalents without using the current quote or changing the input currency | Posted documents and read-only input equivalents | Yes — [document recipe](../ui/recipes/composite_document.md) |
| 2026-12-25 | DetailPageTemplate / AppDetailHeader / AppDetailFields | additive | Compose a summary card, responsive field grid and optional attachment and event aside | Entity and document detail pages | Yes — [detail recipe](../ui/recipes/detail.md) |
| 2026-12-25 | showTransactionDialog / EntityEditorSecondaryAction | additive | Reuse one guarded modal scroll with a fixed summary and independently enabled secondary submission | Short operations | Yes — [editor contract](../ui/editors.md) |
| 2026-12-25 | AppDateRangeField | additive | Provide one date range control with confirmed calendar shortcuts and explicit clearing | Lists backed by inclusive date filters | Yes — [engine configuration](../ui/recipes/crud_engine_configuration.md) |
| 2026-12-25 | AppFieldShell / standard form inputs | additive | Align external labels and single-line controls while retaining inline validation | Text, date, entity, dropdown, money, and FX inputs | Yes — [layout rules](../ui/layout_rules.md) |
| 2026-12-25 | ListStatsBar.standard / AppStatCard | additive | Standard summary uses two to four prominent metrics and a distinct unavailable state | CRUD list statsBuilder | Yes — [engine configuration](../ui/recipes/crud_engine_configuration.md) |
| 2026-12-25 | AppSplitButton / AppMenuEntryContent | additive | Render optional descriptions and icons consistently in split and standalone menus | CRUD add menus and existing split actions | Yes — [engine configuration](../ui/recipes/crud_engine_configuration.md) |
| 2026-12-21 | ProductWorkPanelAccess / market cost integration DTO | additive | Pilot role eligibility and shared cost transport contract; costs owns API calls | Product tasks, invoice, cost list, pricing | Yes — [ADR 0011](../architecture/ADR/0011-product-work-panel.md) |
| 2026-12-21 | DataTableColumn.pinnedWidth | additive | Token-resolved fixed width in pinned horizontal tables; existing flex behavior unchanged | Sales Units | Yes — [cleanup brief](../briefs/product-sales-units-cleanup.md) |
| 2026-12-21 | KnownPermissionCodes | additive | Recognize catalog.view without granting it client-side | AccessSnapshot and product identity | Yes — [WorkPanel contracts](../backend/work-panel-contracts.md) |
| 2026-12-21 | PrintDocumentService, ESC/POS encoder, printer settings and Web Serial | change | Report excess page width before sending, feed per page, recover corrupt settings and disambiguate granted ports | Print settings and product printing | Yes — [printing contract](../backend/PRINTING_CONTRACT_2026-12-17.md) |
| 2026-12-21 | SwitchThemeData | change | Distinguish all four selected and disabled combinations in light and dark themes | AppSwitch and Material Switch consumers | Yes — [settings recipe](../ui/recipes/settings.md) |
| 2026-12-21 | CrudListConfig and ListAddAction | additive | Allow a split create action and size header extras to content | Template list and existing CRUD headers | Yes — [engine configuration](../ui/recipes/crud_engine_configuration.md) |
| 2026-12-21 | PrintTemplateCodec and JSON file port | additive | Report missing and unknown field paths and provide platform JSON file selection and saving | Template import and export | Yes — [JSON format](../printing/TEMPLATE_JSON.md) |
| 2026-12-21 | ApiException and ApiClient | additive | Preserve database error codes for HTTP 404 responses | Product printing RPC signature fallback | Yes — [printing contract](../backend/PRINTING_CONTRACT_2026-12-17.md) |
| 2026-12-20 | NavKeys | change | Localized ERP module labels | AppShell destinations | Yes — [sidebar behavior](../ui/sidebar_behavior.md) |
| 2026-12-20 | [CrudListConfig](../../lib/app/core/presentation/widgets/crud_list/crud_list_config.dart), CrudListScreen | change | Allow list labels to follow active query; null retains static defaults | Finance categories/reasons; [Brief](../briefs/finance-categories-reasons.md) | Yes — [compatibility test](../../test/core/presentation/widgets/crud_list/crud_list_config_test.dart) |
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
| 2026-12-20 | PrintStorageImageAssetResolver, print renderer DI | new/change | Read-only public print-assets GET with safe-path/size/image validation, in-flight coalescing and bounded cache; no Storage mutation surface | Print template editor preview and shared PrintTemplateRenderer consumers | Yes — [Core map](../architecture/CORE_MAP.md), [P4.2 editor spec](../design/specs/PRINT_P4_2_EDITOR.md), resolver tests |
| 2026-12-19 | CoreEntityPickerField compatibility constructor | change | Normalize existing call sites into EntityPickerSource internally, including remaining currency, party, pricing and catalog reference fields; no new access or query behavior | Existing picker consumers, no UI migration | Yes — [picker contract](../ui/entity_picker.md) |
| 2026-12-20 | AppFontFamily / app_text_styles.dart | change | Match the bundled pubspec font-family identifiers; avoid unintended fallback when Arabic glyphs are rendered | Light/dark app themes and codeMono roles; print renderer already uses the registered identifiers | Yes — [design system](../architecture/DESIGN_SYSTEM.md), [pitfall](../architecture/KNOWN_PITFALLS.md), [guard](../../test/architecture/font_family_declared_test.dart) |
| 2026-12-20 | ErpErrorKeys.partyVersionConflict | change | Align the B-75 documented ERP33 code with the existing translation registry and CI contract | Party role version-conflict error mapping; no save flow changes | Yes — [localization](../architecture/LOCALIZATION.md), [error tests](../../test/core/error/erp_error_test.dart) |
| 2026-12-20 | PrintTemplateLimits and PrintTemplateCodec | change | Keep the 1000 mm width/margin bound while supporting the documented 2000 mm physical page-height bound for explicit and derived sheet heights | Print template editor, JSON import/export, renderer and repository consumers | Yes — [P4.2 JSON transfer spec](../design/specs/PRINT_P4_2_JSON_TRANSFER.md), codec tests |

| 2026-12-20 | CrudListConfig / ListToolbarConfig / AppTabs / CrudFlowsConfig | additive | Query-owned toolbar view selector, label-only tabs and scope guard for both status transitions | Finance categories/reasons and bank accounts | Yes — [CRUD engine](../ui/recipes/crud_engine_configuration.md) |
| 2026-12-20 | CrudConfirmations / CrudFlowsConfig | additive | Optional confirmation of activation as well as deactivation | Finance lists retain their approved confirmation policy; existing screens unchanged | Yes — [CRUD engine](../ui/recipes/crud_engine_configuration.md) |
| 2026-12-20 | DetailPageTemplate / EntityEditorConfig | additive | Optional breadcrumb across detail states, success continuation and guarded page cancel destination; default pop unchanged | Parties detail and role create routes | Yes — [detail recipe](../ui/recipes/detail.md), [editors](../ui/editors.md) |
| 2026-12-20 | PaginatedResult / PaginatedParser | additive | Preserve whether a Supabase count came from the response header; consumers can reject page-length fallback for summary cards. | Parties stats; old paging behavior unchanged | Yes — exact-count regression |

- CAT-09: added adaptive WorkPanel host/shell/controller, width tokens, user/module width preference and optional fixed header on AppDetailsPanel. See [contract](../ui/work_panel.md).

- CAT-09: narrow AccountingCostOperations port with preview, currency and atomic batch result contracts; composition root supplies the existing CostsRepository. No RPC in Core.

- CAT-09: WorkPanelShell.executionEnabled separates a visible disabled execute action from a read-only panel.

- CAT-09: ProductTaskLauncher composition port for a permitted cost task overlay from invoice lines without importing the catalog feature.

- 2026-12-22 — `AppConfig.productRollups`: additive default-off B9 capability (`PRODUCT_ROLLUPS` build define), catalog list aggregate requests only. [Backend B9](../backend/pending_migrations/39_product_line_rollups.sql); [request budget test](../../test/features/catalog/shared/data/product_rollup_repository_test.dart).

- CAT-10 — `DataRowExpansion<T>` controlled lazy disclosure in AppDataTable, AppDataView and CrudDataSection (table/pinned, cards and grid). Parent record selection and pagination are unchanged; null preserves the prior behavior. [Core map](../architecture/CORE_MAP.md) · [responsive test](../../test/core/presentation/widgets/data_row_expansion_test.dart).

- CAT-10 — ProductTaskLauncher.open accepts module ID, product ID and explicit variant IDs (null = whole product; empty is rejected). WorkPanelHost.showSheet allows independently disabling drag; task screens guard dirty route pops. Existing openCost remains as a compatibility adapter. [WorkPanel contract](../ui/work_panel.md).

- CAT-10 — `AppConfig.productActivity` additive default-off `PRODUCT_ACTIVITY` capability; no request before B5 is verified/deployed. [Stage 14 brief](../briefs/cost-product-history.md).

- CAT-10 — WorkPanelSaveMode.readOnly labels non-mutating task panels accurately; no execute/dirty-save semantics are added. [Product read modules](../briefs/product-read-modules.md).

- 2026-12-22 — AppDataView card/grid expansion preserves the original unkeyed tile behavior when expansion is absent; stable parent IDs are required only for expanded views. Regression: `app_data_view_responsive_test.dart`. [Core map](../architecture/CORE_MAP.md).

- 2026-12-22 — ProductLineDocumentAdapter: interface-only bridge for purchase documents to catalog-owned ProductLine; document permission and persistence remain with purchasing. [Product-line contract](../ui/product_line.md).

- 2026-12-22 — ProductTaskLauncher.open gains optional historyOnly mode; catalog renders activity without mounting mutation editor. [Product-line contract](../ui/product_line.md).
| 2026-12-23 | `core/presentation/widgets/work_panel/work_panel_shell.dart` | change | `showSizeControls` flag; scope scrolls with the body; no badge for immediate save | product work panels (cost, price, quantity, read-only) | No: layout only, the panel contract is unchanged |
| 2026-12-23 | `core/presentation/widgets/work_panel/work_panel_shell.dart` | change | optional `executeLabel` names the primary action | price and cost panels | No: additive, default label unchanged |
- 2026-12-24 — Added `AppModuleOverviewTemplate` and `AppModuleOverviewCard` as shared Core navigation primitives. Catalog, Finance, Pricing, Parties, Purchasing, Organization and Administration now use the shared page frame/card contract with explicit overview routes. Search, grouping, page frame and card structure are centralized; feature routes and localized content remain feature-owned. [Core map](../architecture/CORE_MAP.md) · [Usage](../architecture/CORE_USAGE.md) · [Module overview contract](../ui/module_overview.md) · [Core test](../../test/core/presentation/widgets/app_module_overview_template_test.dart).

- AllocationTable supports overdue dates and switches to document cards in compact constraints. The feature supplies the currency-aware editor.
- AppPageHeader stacks content-width actions when the available width is mobile to preserve the title and count.

- B7 — Added `AppIcons.remove` for decrementing count fields through the shared `AppIconButton` contract. No existing icon or sizing changes.
- B9 — CrudDataSection/AppDataView expose the existing `pinFirstColumn` opt-in (default unchanged); neutral PurchaseProposal contract carries only identities, warehouse and quantities to composition-root purchasing launcher. [Brief](../briefs/inventory-reorder-levels-b9.md).

