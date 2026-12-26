# Confirmed Core gaps — inventory, not implementation

Baseline: integration/v2-intake-print-picker-combined @ a1102228c81147c121d6473d231b204b2678b91f. These are missing shared behaviors/contracts verified against source; not a feature wishlist. Do not add a component simply because it appears here. Study at least two real consumers or a strong architectural justification ([ADR-0001](../architecture/ADR/0001-core-boundaries-and-documentation-authority.md)); write a Brief, decide minimal contract and tests, then implement in a separate Core task. Priority P1 = widespread or correctness risk; P2 = next shared layout need; P3 = optional if justified.

## Shared layout and editor gaps

| Priority | Verified absence / evidence | Affected existing screens | Required next work (proposed, not existing API) |
|---|---|---|---|
| P1 — implemented (step 1; `9a335259a694`; [CI green](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50548712508)) | Original gap: no titled semantic form section/layout component in Core; AppCard is a surface only, CrudEditorDialog only spaces direct Column children | BankEditor, CashboxEditor, FinancialAccountEditor, Org editors, Costs editor, Brands/Colors custom sections | **FormSection implemented**: AppKey title/description, sm header and smMd fields; migration of existing consumers remains separate. |
| P1 — implemented (step 1; `9a335259a694`; [CI green](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50548712508)) | Original gap: no responsive semantic field row/field-width policy in Core; AppComponentSize has search/filter/card/pagination widths, no percent/date/amount/name widths | Costs search/currency controls stretch, standalone finance/Org/parties editors and settings | **FormFieldRow, AppFieldWidth and FormFieldConstraint implemented**, opt-in AppTextField/AppDatePickerField/CoreEntityPickerField; pane-aware width, smMd gaps; template caps available for later steps. |
| P1 — implemented (step 3; `db881ee167c1`; CI verification required) | Original gap: generic master editor lifecycle absent apart from CRUD/BaseCubit coupling | Bank/BankAccount, Cashbox/Currency, FinancialAccount, Branch/Warehouse, CostEditor, Address/SupplierNote, PartyRoleEditor | **EntityEditor + EntityEditorConfig**, page/dialog, shared save/validation/dirty/errors and CRUD compatibility adapter; [independent migration plan](editors.md) remains separate. |
| P1 — implemented (step 2; `c0abe4fa8470`; [CI green](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50549901217)) | Original gap: FormPageTemplate lacked a cap/gutter and used full-width Save | SystemSettingsScreen, OrgScreen, PartyDetailPage, PartyRoleEditor, finance denied/loading wrappers | **FormPageTemplate** 720 centered cap, page gutter, existing scroll ownership, optional FormActionBar actions; dialog lifecycle migration is separate. |
| P2 — implemented (step 2; `c0abe4fa8470`; [CI green](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50549901217)) | Original gap: no shared directional full-page action group | FormPageTemplate save; Org card actions, Costs standalone page, SystemSettings action groups | **AppButtonGroup + FormActionBar**, token-width label and minimum footer width, no forced wide action. Legacy explicit tight parents and dialog footer retained for compatibility. |
| P2 — implemented (step 5; `01c64ac49676`; CI verification required) | Original gap: no full detail/settings page composition | ProductDetailsPage, PartyDetailPage, OrgScreen, SystemSettingsScreen, PurchaseInvoiceDetailsScreen | **DetailPageTemplate / SettingsPageTemplate / AppPageSection**, semantic caps, states, cards; no existing migration. Financial-report-specific contract only if justified. |
| P2 — implemented (step 5; `01c64ac49676`; CI verification required) | Original gap: dashboard lacked max content width | HomeScreen and dashboards | **DashboardTemplate** centered ScreenEngine cap, retains GridView scroll. |
| P2 — implemented (step 5; `01c64ac49676`; CI verification required) | Original gap: no shared wizard shell | ProductWizardPage, PartyRoleEditor | **WizardScaffold**, controlled steps and validation, busy/dirty guard; feature owns draft, no migration. |
| P2 — implemented (step 6; `e6b3634c0367`; CI verification required) | Original gap: unconditional search/refresh/header statistics | Bounded reference and flat read-only lists | **CrudCapabilities.showSearch/showRefresh/showStats** independent opt-outs, defaults unchanged; retries, other toolbar actions, counts and header extras preserved. |

| P2 — implemented (step 7; `2d16424de59f`; CI verification required) | Original gap: list guard missed AppDataView and routes outside pages | Costs, Costs History, Org, price alerts and independent editors | **Screen registry and typed exception gate** plus direct dialog/spacing/deprecated-use checks. The actual records are in [crud_exceptions.dart](../../test/architecture/crud_exceptions.dart); migration remains separate. |

## Integration and picker gaps

| Priority | Verified gap | Affected | Follow-up |
|---|---|---|---|
| P1 — implemented (step 4; `903503613076`; [CI green](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50550704349)) | Original gap: no typed cross-feature lookup source/registration | Costs currency, catalog lookups, finance/party/invoice references | **EntityPickerSource + typed GetIt registration + CoreEntityPickerField.fromSource**; catalog, Costs and finance reference/currency pickers adapted, old constructor remains. All legacy façade calls now normalize into the source snapshot; existing domain providers retain scoping. Shared DI registration is added only when a real cross-feature provider is required. |
| P1 | CrudListScreen has appropriate standard flows but finance/parties use extraRowActions with showRowActions:false and some custom add/editor flows to model different permissions | Banks, Cashboxes, FinancialAccounts, Parties | Study whether existing CrudFlowsConfig can express each policy; extend only genuine missing permission/flow contract, migrate repeated logic rather than forcing one manage permission |


## Screen study gaps (verified on finance foundation)

| Priority | Verified gap | Consumers and proposed next work (not implementation) |
|---|---|---|
| P1 — deferred | AppBreadcrumb accepts items only; no back button or visibility policy. CrudListConfig.breadcrumb is required and each feature builds its own trail. | Finance, catalog, Org; separate shared breadcrumb/navigation settings task, preserve existing defaults and direct-link behavior. |
| P2 — deferred | No central field visibility contract. SystemSettingKey whitelists negative stock, cost method, require cost on sale, discount max, timezone; BasicInfoBlock mounts brand picker unconditionally. AppSettingsManager persists sidebar labels and view mode but not fields. | Product wizard/details, brand-related consumers; study persisted preference scope and required fields, data preservation and permissions; no local conditions or invented setting. |

| P2 | Toolbar view-switch integration is not a dedicated contract: AppTabs controls selectedIndex and mounts tab contents, AppSwitch handles a controlled boolean; AppChipSelect is not approved as a filter. | Categories/reasons and product sales units (SalesUnitsTabSpec already controls per-tab columns, control state and primary action label). Reuse existing view controls first; prove two consumers before proposing shared toolbar contract. View switching is not a filter. |
| P2 — study before change | CoreEntityPickerField.fromSource has fieldWidth and clearable but no compact toolbar variant; FilterBar places filterControls in its responsive panel, not the always-visible search row. | Study actual entity filters for bank accounts/cashboxes and Costs. Use current slots and width tokens first, including activeFilters removal; if a verified layout issue remains, propose optional compact mode in separate Core task, no parallel picker or raw dropdown. |

### Resolved in finance batch 2

- CrudListConfig now has nullable query-aware add-label and search-hint resolvers. Null preserves existing static labels; dynamic sort remains provided by CrudSortConfig.

### Deferred breadcrumb/back work

- Files: `app_breadcrumb.dart`, `crud_list_config.dart`, `crud_list_screen.dart`, `list_page_template.part.dart`, `app_page_header.dart`, `app_settings_manager.dart`, `storage_keys.dart`, feature configs and routes. Tests: `app_breadcrumb_test.dart`, `crud_list_config_test.dart`, `crud_list_screen_test.dart`, `list_page_template_test.dart` plus router and feature tests.
- Risk: required breadcrumb slots have already been sensitive to navigation changes in CI; hiding a trail can remove the only way back from a direct link. Directionality, dirty editors, shell branch history and persistence defaults need regression tests. Estimate 2–3 working days, subject to consumer audit and preference-scope decision.
- Separate Core task: inventory consumers and decide stored preference scope, define optional back/visibility contract preserving defaults and dirty guards, test RTL/LTR and deep-link fallback, migrate consumers incrementally, then run full CI and update CORE_CHANGELOG. Do not implement during finance foundation.
- Field visibility is separate: verify current settings and decide which settings are user/device/system scoped, which fields are required, and how existing values are retained. This phase is inventory only.
- Financial balance cards are deferred unless authoritative server aggregation exists per currency and access scope; never infer totals from paginated rows.

### Existing implementation debt — not a missing Core component

- CostsScreen/CostsHistoryScreen bypass the existing engine despite PagedListCubit; migrate to CrudListScreen (history is flat). No new renderer is required.
- No standard bulk duplicate/archive/export contract; these are not confirmed required features. Use existing slots only for justified needs, study new shared contracts if real consumers arise.

See [enforcement.md](enforcement.md) for precise test blind spots. Do not implement any gap while changing documentation; use [CORE_CHANGELOG](../core/CORE_CHANGELOG.md) for actual future changes only.


## Finance and inventory standard

- Core now supports the field shell, inclusive date range, standard list cards, split-menu descriptions, fixed transaction footer, responsive detail layout and posted-money display. Adoption follows the [screen standard](screen_standard.md).
- Finance summary cards require scoped server aggregates. Until deployed, use server counts only and track missing financial aggregation in [backend requests](../backend/BACKEND_REQUESTS.md).

- A7: PDF/Excel statement export deferred; needs a shared export pipeline with branch scope and native currency.
