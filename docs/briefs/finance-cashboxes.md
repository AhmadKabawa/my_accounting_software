# Screen Design Brief — Cashboxes

- Route: `/finance/cashboxes`; type: flat CRUD list (nested child where applicable).
- Reviewer: project owner; explicit decisions in PR #272, including amended filter rule. Implementation completed on PR #273 (Draft).
- References: [screen](../../lib/app/features/finance/cashboxes/presentation/pages/cashboxes_page.dart) and [config](../../lib/app/features/finance/cashboxes/presentation/cashboxes_list_config.dart); [data contract](../backend/DATA_MODEL.md), [filter study](../ui/screen_study_rules.md), [capabilities](../ui/screen_capabilities.md), [picker contract](../ui/entity_picker.md).
- Contract: cashboxes: id,branch_id,name,unique code,is_active; cashbox_accounts cashbox_id+currency_id unique, filter by reverse FK existence.
- Access: CashboxAccess.canRead; finance.manage or pos.manage + operating branch write; branch filters only AccessSnapshot.canView; RLS.
- Exceptions: no screen-engine exception. Central breadcrumb/back and field visibility remain deferred Core studies.
- Use only approved filters; no enum chips or raw dropdowns. Entity filter, where needed, uses currently readable owner source, stable IDs, clearable width and activeFilters. If no trusted server count omit that group; never fall back to page count.

## Capability matrix

| Capability | Yes/No | Reason (one line) |
|---|---|---|
| Header count | Yes | CrudCapabilities.showCount; authorized query total; sufficient by itself for cashbox currencies. |
| Statistics/KPIs | Yes | statsBuilder + ListStatsBar/StatItem, separate count Cubit, onMutated; Exact server totals from three scoped paginated queries; stale responses ignored and failed counts remain unavailable; no sum. |
| Search | Yes | PagedQuery.withSearch + PagedListCubit.searchChanged; Name/code search. |
| Filters / clear chips | Yes | statsBuilder/selectedFilter and filterControls/activeFilters as applicable; Status cards + clearable CoreEntityPickerField.fromSource controls; branch options come only from AccessSnapshot.viewableBranches, currency options are owner-loaded and filter the cashbox_accounts reverse relation. |
| Sort | Yes | CrudSortConfig and query mapping; name, branch(name) relation; stable id; code displayed/searchable. |
| Paging / page-size | Yes | PagedListCubit, stable server id tie-break; keep pagination even when commonly small. |
| Table | Yes | CrudDataSection.columns, with status and relevant identity. |
| Cards | Yes | CrudDataSection.cardBuilder for mobile, with matching permitted actions. |
| Grid | No | Dense reference data; no visual grid renderer. |
| View switching | No | Single entity set; Table/Card mode is not a separate data view. |
| Central field visibility | No | No approved global field contract; [Core gap](../ui/core_gaps.md). |
| Mode persistence | Yes | ViewModeCubit + screenId; table/cards on supported widths. |
| Selection | No | No permitted bulk operation justifies row selection; bulkSelection false. |
| Bulk actions | No | Status actions are individually scoped and confirmed. |
| Add / quick create | Yes | showAddAction + existing EntityEditor; CashboxEditor manages operating branch; no quick add in filters. |
| Edit | Yes | CashboxEditor validates original and new branch permissions. |
| Duplicate | No | Unique code, branch and dependent balances/accounts must not be copied. |
| Delete | No | No supported delete. No unsupported action; canDelete only if backend supports deletion. |
| Archive / activate / deactivate | Yes | Existing row active state and confirmed toggle; no separate archive transition. |
| Per-row actions | Yes | AppRowActions; Edit/status per branch; open currencies with read access; preserve custom scoped policies. |
| Export | No | No list export contract requested. |
| Printing | No | Reference list, not a printable business document. |
| Empty without filters | Yes | CrudEmptyState with permitted create only. |
| No results | Yes | CrudEmptyState noResults and clearFilters when search or filters active. |
| Loading | Yes | CrudListStateView, skeleton and editor busy state. |
| Error / retry / stale | Yes | CrudListStateView, onRetry, refreshFailure; count absence does not fabricate numbers. |
| Refresh | Yes | PagedListCubit.refresh, stats refresh after successful mutation where applicable. |
| Branch/role access | Yes | CashboxAccess.canRead; finance.manage or pos.manage + operating branch write; branch filters only AccessSnapshot.canView; RLS. |
| Currency/units | Yes | Currency filter identifies linked currency, not parent balance. |
| Open detail | Yes | Open child list by ID. |
| Detail identity / status | No | No standalone detail screen; identity and status shown in list rows, parent name when nested. |
| Detail sections / tabs | No | No detail-page section; use query-driven list view when applicable. |
| Related records / usage | Yes | Open separately scoped currencies list. |
| Breadcrumb / back | Yes | One finance AppBreadcrumb helper with NavKeys.finance, current label and real parent identity/navigation for nested route; central visibility/back deferred. |
| Confirmation + dirty | Yes | Shared confirmation and EntityEditor lifecycle; no unconfirmed status mutation. |
| Entity selection | Yes | Cashbox is parent for currency accounts; owner branch/currency filter sources. |
| Responsive phone/tablet/desktop | Yes | Core page/toolbar/card wrappers; test narrow and desktop widths, overflow-free wrap. |
| RTL/LTR, language | Yes | AppKey ar/en, runtime parent names, directional alignment and tooltips. |
| Theme/density/accessibility | Yes | Core semantic tokens, status labels, accessible actions and selection. |
| Report period/totals/drill-down | No | Reference maintenance, no report or money aggregation. |
| Wizard progress/resume | No | Single editor/CRUD flow, no multi-step journey. |

## Verification plan
- Test query copy/clear/reset, stable server mapping and pagination; exact-count cases (unavailable header, status/value selection, scope, no page-derived number) where used; ensure forbidden filter components absent.
- Test create/edit/status success/failure, denied access and scoped row behavior; persisted direct links and parent breadcrumb for nested list, view-kind switch where applicable.
- Run Analyze, architecture/translation guards and all five test shards; verify narrow/desktop and RTL/LTR widget behavior; report actual device/RLS verification separately.

## بحاجة موافقة
- No pending approval for the selected capabilities. Any required deviation or unverified backend relation is deferred, not silently implemented.


## Implementation verification
- PR head: `d47d55b825d0c38387d80bb989edf291ab4f5d83`.
- GitHub Actions run [50696501968](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50696501968) passed Analyze, all five full-test shards and the CI gate.
- Flutter/Dart was not run locally; verification is from GitHub Actions only.

- Correction: see [finance template corrections](finance-template-corrections.md) for updated toolbar, row flow, breadcrumb and filter policy.
