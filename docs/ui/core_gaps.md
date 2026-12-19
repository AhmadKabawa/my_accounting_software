# Confirmed Core gaps — inventory, not implementation

Baseline: integration/v2-intake-print-picker-combined @ a1102228c81147c121d6473d231b204b2678b91f. These are missing shared behaviors/contracts verified against source; not a feature wishlist. Do not add a component simply because it appears here. Study at least two real consumers or a strong architectural justification ([ADR-0001](../architecture/ADR/0001-core-boundaries-and-documentation-authority.md)); write a Brief, decide minimal contract and tests, then implement in a separate Core task. Priority P1 = widespread or correctness risk; P2 = next shared layout need; P3 = optional if justified.

## Shared layout and editor gaps

| Priority | Verified absence / evidence | Affected existing screens | Required next work (proposed, not existing API) |
|---|---|---|---|
| P1 — implemented (step 1; `9a335259a694`; [CI green](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50548712508)) | Original gap: no titled semantic form section/layout component in Core; AppCard is a surface only, CrudEditorDialog only spaces direct Column children | BankEditor, CashboxEditor, FinancialAccountEditor, Org editors, Costs editor, Brands/Colors custom sections | **FormSection implemented**: AppKey title/description, sm header and smMd fields; migration of existing consumers remains separate. |
| P1 — implemented (step 1; `9a335259a694`; [CI green](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50548712508)) | Original gap: no responsive semantic field row/field-width policy in Core; AppComponentSize has search/filter/card/pagination widths, no percent/date/amount/name widths | Costs search/currency controls stretch, standalone finance/Org/parties editors and settings | **FormFieldRow, AppFieldWidth and FormFieldConstraint implemented**, opt-in AppTextField/AppDatePickerField/CoreEntityPickerField; pane-aware width, smMd gaps; template caps available for later steps. |
| P1 | Generic master editor lifecycle not available apart from CrudEditorDialog's BaseCubit/CrudEditorMode coupling; AppFormDialog is shell with feature-owned busy/dirty/save | Bank/BankAccount, Cashbox/Currency, FinancialAccount, Branch/Warehouse, CostEditor, Address/SupplierNote, PartyRoleEditor | Generalize or adapt existing CrudEditorDialog for base entities outside CRUD; preserve compatibility, one editor launcher and effect mapping; migrate the consumers |
| P1 — implemented (step 2; `c0abe4fa8470`; [CI green](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50549901217)) | Original gap: FormPageTemplate lacked a cap/gutter and used full-width Save | SystemSettingsScreen, OrgScreen, PartyDetailPage, PartyRoleEditor, finance denied/loading wrappers | **FormPageTemplate** 720 centered cap, page gutter, existing scroll ownership, optional FormActionBar actions; dialog lifecycle migration is separate. |
| P2 — implemented (step 2; `c0abe4fa8470`; [CI green](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50549901217)) | Original gap: no shared directional full-page action group | FormPageTemplate save; Org card actions, Costs standalone page, SystemSettings action groups | **AppButtonGroup + FormActionBar**, token-width label and minimum footer width, no forced wide action. Legacy explicit tight parents and dialog footer retained for compatibility. |
| P2 | AppPageBody exists, AppDetailsPanel is inline panel; no full detail/settings/report-specific composition with shared section/state contract | ProductDetailsPage, PartyDetailPage, OrgScreen, SystemSettingsScreen, PurchaseInvoiceDetailsScreen | Study real shared sections, compose existing frames or extend centrally for detail/settings; report only when concrete consumers exist |
| P2 | DashboardTemplate exists but owns GridView scroll, no AppPageBody-equivalent max width (form/dashboard differ from list) | HomeScreen and future report dashboards | Unify cap and scroll strategy without nesting scroll or changing dashboard semantics |
| P2 | AppStepper is indicator only; no reusable multi-step state/guard shell | ProductWizardPage, PartyRoleEditor step flow | Study shared transition/guard/finish UI; retain domain validation in feature |
| P2 | CrudListScreen unconditionally wires searchChanged/refresh and FilterBar search; CrudCapabilities has no hide search/refresh policy | Bounded reference lists or future read-only lists where search/refresh is not useful; all current configs forced to accept hints | Add opt-out only after a real Brief justifies it; avoid removing useful controls, no fake no-op search |

## Integration and picker gaps

| Priority | Verified gap | Affected | Follow-up |
|---|---|---|---|
| P1 — implemented (step 4; `903503613076`; CI verification required) | Original gap: no typed cross-feature lookup source/registration | Costs currency, catalog lookups, finance/party/invoice references | **EntityPickerSource + typed GetIt registration + CoreEntityPickerField.fromSource**; catalog, Costs and finance reference/currency pickers adapted, old constructor remains. Existing domain providers retain scoping; shared adapter adoption for additional entities is incremental. |
| P1 | CrudListScreen has appropriate standard flows but finance/parties use extraRowActions with showRowActions:false and some custom add/editor flows to model different permissions | Banks, Cashboxes, FinancialAccounts, Parties | Study whether existing CrudFlowsConfig can express each policy; extend only genuine missing permission/flow contract, migrate repeated logic rather than forcing one manage permission |


### Existing implementation debt — not a missing Core component

- CostsScreen/CostsHistoryScreen bypass the existing engine despite PagedListCubit; migrate to CrudListScreen (history is flat). No new renderer is required.
- No standard bulk duplicate/archive/export contract; these are not confirmed required features. Use existing slots only for justified needs, study new shared contracts if real consumers arise.

See [enforcement.md](enforcement.md) for precise test blind spots. Do not implement any gap while changing documentation; use [CORE_CHANGELOG](../core/CORE_CHANGELOG.md) for actual future changes only.
