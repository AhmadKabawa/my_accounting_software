# Screen capabilities and Screen Design Brief

**Study first; decide second; implement last.** Before any new list/detail/other screen or substantial redesign, classify it using [screen type decision](screen_type_decision.md). Record each row below as Yes/No plus one concrete reason, including why a capability is unsafe or unnecessary. Do not interpret a capability as a requirement to ship it; necessary error/access/RTL behavior cannot be opted out for convenience. Distinguish not applicable from Core gap. Revisit decisions when requirements change. Apply [screen study rules](screen_study_rules.md) for nested routes, multi-view lists, summary cards, duplication and field visibility; show the completed Brief to the project owner before Dart.

## Capability matrix

| Capability | Enable when / omit when | Actual activation point or gap |
|---|---|---|
| Header count | Count helps judge scope; omit if misleading, unavailable or not a list | CrudCapabilities.showCount; query total |
| Statistics/KPIs | Meaningful actionable aggregate; omit duplicate/no trustworthy aggregate | CrudCapabilities.showStats, CrudListConfig.statsBuilder, ListStatsBar, StatItem; providersWrapper/onMutated |
| Search | Users locate records; omit only for bounded fixed values, document reason | CrudCapabilities.showSearch, PagedQuery, PagedListCubit.searchChanged, searchHintKey |
| Filters / clear chips | Approved types only: server-count cards (up to two rows, five values per dimension) and scoped entity picker; other filters require approval | statsBuilder, selectedFilter, CoreEntityPickerField.fromSource, filterControls/activeFilters; [study rules](screen_study_rules.md#6-طريقة-عرض-الفلاتر--نوعان-فقط) |
| Sort | Different useful ordering; omit unsupported fields; stable server tie-break | CrudSortConfig, column sortKey, query; empty options if no selectable sort |
| Paging / page-size | Large/remote dataset; omit for bounded children only | PagedQuery, PagedListCubit, CrudListConfig.onPageSizeChanged, AppDataView |
| Table | Compare fields/amounts at width; omit when primarily visual or not feasible | viewModes, CrudDataSection.columns |
| Cards | Small-screen readability/record identity; omit only if alternate readable representation | viewModes, cardBuilder |
| Grid | Visual previews/color/images; omit for dense financial records | viewModes + gridBuilder; do not advertise grid without renderer |
| View switching | Distinct data views; per-view toolbar/columns/actions; omit for single dataset | AppTabs/AppSwitch (view controls, not filters), filterControls, CrudSortConfig.optionsForQuery/optionsForState; dynamic add/search labels gap |
| Central field visibility | Consistent approved setting across consumers; no local flag; omit if no supported policy | AppSettingsManager/SystemSettingKey do not yet provide a field policy; [gap](core_gaps.md) |
| Mode persistence | Users switch meaningful modes; no switch for single mode | CrudListScreen/ViewModeCubit and screenId |
| Selection | Multi-row action genuinely saves work; omit if none permitted | CrudCapabilities.bulkSelection, engine selection scope |
| Bulk actions | Safe repeated operation with explicit result per row; omit transactional/unsafe | CrudBulkConfig or extraBulkActions; PagedListCubit.runBulk |
| Add / quick create | Users may create; omit read-only, immutable or backend unsupported | showAddAction, flows.showEditor/onAdd; picker checklist |
| Edit | Business allows changes; omit posted/immutable records | flows.showEditor, canEdit, CrudEditorDialog; editor contract |
| Duplicate | Useful template reuse with safe seed; omit if transaction/history or unsafe | capabilities.duplicate + CrudLabels.duplicate + flows.showEditor; [rules](duplicate_rules.md) |
| Delete | Legal unreferenced record only; omit unsupported, disable with reason per record | flows.delete/canDelete + labels; bulk delete independently |
| Archive / activate / deactivate | Domain supports state transitions; omit if none | CrudStatusColumnConfig and flows.activate/deactivate/isActive; archive custom domain policy |
| Per-row actions | Useful permitted action; omit unsupported | showRowActions, flows, CrudDataSection.extraRowActions; AppRowActions |
| Export | User needs authorized data extract; omit if unnecessary/no contract | extraToolbarActions or report feature; verify export scope, no assumed generic exporter |
| Printing | Required physical document/label/report; omit otherwise | print service/transport in Core, feature document fields; toolbar/row action |
| Empty without filters | New dataset, no authorized records; include recovery/create only if permitted | CrudEmptyState/AppEmptyState |
| No results | Filters/search find nothing; show reset, not create data blindly | CrudEmptyState noResults keys, clearFilters |
| Loading | Async read/write; include skeleton/progress and prevent conflicting actions | CrudListStateView; AppSkeleton/AppLoadingIndicator; editor busy |
| Error / retry / stale | Remote failure; retain usable stale data and explain | CrudListStateView, onRetry, refreshFailure, InlineBanner |
| Refresh | Remote updates or retry; omit manual on purely static content | CrudCapabilities.showRefresh, PagedListCubit.refresh |
| Branch/role access | Always study view/manage/action scope; omit branch selector if global only | AccessCubit, access snapshot, manageAccess, feature scoped query/RLS |
| Currency/units | Amount or unit-sensitive data; omit unrelated entities | Money, AmountFormatter, entity options and backend validation |
| Open detail | More properties/actions/relations than row; omit if simple editor sufficient | CrudDataSection.onRowTap, extraRowActions, route registry |
| Detail identity / status | Distinguish entity, parent and validity; omit status only if absent | AppPageHeader, AppBadge, AppCard |
| Detail sections / tabs | Group meaningful independent data; tabs when sections would overwhelm | DetailPageTemplate, AppPageSection, AppTabs, AppDetailsPanel when inline |
| Related records / usage | Decision depends on relations; omit redundant queries | Scoped related list/data section with permissions |
| Breadcrumb / back | Nested route or non-obvious context; omit redundancy on root only | CrudListConfig.breadcrumb, AppBreadcrumb, GoRouter |
| Confirmation + dirty | Destructive/irreversible action or unsaved mutations; omit only no mutation | AppFormDialog, FormPageTemplate dirty, UnsavedChangesGuard, confirm dialog |
| Entity selection | Entity references used elsewhere; omit if never selected with reason | [Entity picker checklist](entity_picker.md) |
| Responsive phone/tablet/desktop | Always; fewer columns, reflow controls without clipping | AppPageBody, context.ui, actual content constraints; [layout](layout_rules.md) |
| RTL/LTR, language | Always; labels, keyboard and bidi numeric/code values | AppKey, directional alignment, context.ui |
| Theme/density/accessibility | Always verify light/dark, keyboard, touch and scaling | AppDensityScope, semantic colors, AppButton/AppIconButton/tooltip |
| Report period/totals/drill-down | Only for aggregation; report definitions and scope must be grounded | DashboardTemplate, ListStatsBar or report composition, domain use case |
| Wizard progress/resume | Only for multi-step dependency; persist only if supported | AppStepper and feature Cubit/guard |

Always distinguish feature-specific data/query/callback policy from engine UI. If an existing config cannot express a justified choice (e.g. dynamic add/search labels), log [Core gap](core_gaps.md) and propose the shared contract; do not fork a page. Do not add blanket optional features because Brands or Colors implement them.

## Required Screen Design Brief template

Store in the change description or `docs/briefs/<feature>.md`. Name route(s), screen type, data contract, permissions, reference files, chosen Core APIs, and reviewer. Show the completed Brief to the owner before implementation; explicit approved decisions count as approval. Attach an exception record if applicable. Split by screen before reaching the documentation limit in [AGENTS.md](../../AGENTS.md).

Copy the matrix's capability names into this exact three-column table. Replace every placeholder with Yes/No and one sentence. For each Yes, name the concrete enable point above in the reason and any missing dependency. For required capabilities explain how they are satisfied; do not use a generic “N/A” for every No.

| Capability | Yes/No | Reason (one line) |
|---|---|---|
| Header count | | |
| Statistics/KPIs | | |
| Search | | |
| Filters / clear chips | | |
| Sort | | |
| Paging / page-size | | |
| Table | | |
| Cards | | |
| Grid | | |
| View switching | | |
| Central field visibility | | |
| Mode persistence | | |
| Selection | | |
| Bulk actions | | |
| Add / quick create | | |
| Edit | | |
| Duplicate | | |
| Delete | | |
| Archive / activate / deactivate | | |
| Per-row actions | | |
| Export | | |
| Printing | | |
| Empty without filters | | |
| No results | | |
| Loading | | |
| Error / retry / stale | | |
| Refresh | | |
| Branch/role access | | |
| Currency/units | | |
| Open detail | | |
| Detail identity / status | | |
| Detail sections / tabs | | |
| Related records / usage | | |
| Breadcrumb / back | | |
| Confirmation + dirty | | |
| Entity selection | | |
| Responsive phone/tablet/desktop | | |
| RTL/LTR, language | | |
| Theme/density/accessibility | | |
| Report period/totals/drill-down | | |
| Wizard progress/resume | | |

- [ ] Brief complete before implementation, including every applicable sub-screen and any special capability not listed.
- [ ] Duplicate field-policy table completed if Yes; picker checklist and permission/branch data contract resolved.
- [ ] Every enabled property has an actual data source, config/callback and test/verification plan.
- [ ] Every No has a reason; every exception reviewed; no unsupported stub action.
