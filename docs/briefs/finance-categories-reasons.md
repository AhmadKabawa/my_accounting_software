# Screen Design Brief — Expense categories & payment reasons

- Route: `/finance/categories-reasons` (kind in FinanceMasterQuery and optional URL query parameter); type: flat CRUD list (nested child where applicable).
- Reviewer: project owner; explicit decisions in PR #272, including amended filter rule. Implementation in progress in feat/finance-batch2-a.
- References: [screen](../../lib/app/features/finance/categories_reasons/presentation/finance_master.dart) and [config](../../lib/app/features/finance/categories_reasons/presentation/finance_master_list_config.dart); [data contract](../backend/DATA_MODEL.md), [filter study](../ui/screen_study_rules.md), [capabilities](../ui/screen_capabilities.md), [picker contract](../ui/entity_picker.md).
- Contract: expense_categories: id,name,nullable code,gl_account_id,is_active; payment_reasons: id,name,required code,applies_to,nullable payment_type/gl_account_id,is_active.
- Access: Read authenticated through RLS; accounting.manage or finance.manage to write. FinanceMasterCubit.canManage; no branch.
- Exceptions: no screen-engine exception. Central breadcrumb/back and field visibility remain deferred Core studies.
- Owner decision: payment reasons may have three card rows and over five values in payment type (six legal strings plus unset); each needs exact server counts. No AppChipSelect/AppDropdownMenu filter.
- Owner decision: financial-account picker deferred; gl_account_id is an accounting GL reference, not financial_account_id. No substitute without approval.
- Per-view contract: category → add category, search categories, status only, name/code/status sort, name/code/GL/status columns; reason → add reason, search reasons, status/applies-to/payment-type, extra payment type sort and columns; same permitted edit/status actions specific to current kind. Clear incompatible reason filters/sort on kind change; retain one route and query kind. Core now exposes nullable query-aware add/search label resolvers; null preserves all existing screens. Use existing sort.optionsForQuery.

## Capability matrix

| Capability | Yes/No | Reason (one line) |
|---|---|---|
| Header count | Yes | CrudCapabilities.showCount; authorized query total; sufficient by itself for cashbox currencies. |
| Statistics/KPIs | Yes | statsBuilder + ListStatsBar/StatItem, separate count Cubit, onMutated; Exact counts per status and current kind; exact counts per reason applies-to/payment type; no financial aggregate. |
| Search | Yes | PagedQuery.withSearch + PagedListCubit.searchChanged; Name/code; query.kind controls search label. |
| Filters / clear chips | Yes | statsBuilder/selectedFilter and filterControls/activeFilters as applicable; Status for both views; applies-to and payment-type cards for reasons including unset. Owner approved exception to two rows/five values for reasons only. Financial-account filter deferred by owner: gl_account_id is not financial_account_id. |
| Sort | Yes | CrudSortConfig and query mapping; name, code, status, plus payment type only on reasons, stable id. |
| Paging / page-size | Yes | PagedListCubit, stable server id tie-break; keep pagination even when commonly small. |
| Table | Yes | CrudDataSection.columns, with status and relevant identity. |
| Cards | Yes | CrudDataSection.cardBuilder for mobile, with matching permitted actions. |
| Grid | No | Dense reference data; no visual grid renderer. |
| View switching | Yes | AppTabs in toolbar controls the kind query parameter; dynamic per-kind toolbar/columns/actions and reset incompatible filters. |
| Central field visibility | No | No approved global field contract; [Core gap](../ui/core_gaps.md). |
| Mode persistence | Yes | ViewModeCubit + screenId; table/cards on supported widths. |
| Selection | No | No permitted bulk operation justifies row selection; bulkSelection false. |
| Bulk actions | No | Status actions are individually scoped and confirmed. |
| Add / quick create | Yes | Query-aware toolbar add label and existing EntityEditor; no filter quick add. |
| Edit | Yes | Current FinanceMasterEditor with immutable kind. |
| Duplicate | No | No repeated insertion benefit with unique codes and accounting linkage. |
| Delete | Conditional | Visible but disabled with localized reason; no safe delete endpoint or server canDelete usage contract exists. |
| Archive / activate / deactivate | Yes | Existing row active state and confirmed toggle; no separate archive transition. |
| Per-row actions | Yes | AppRowActions; edit/status disabled without manage permission; delete remains visible but disabled because no safe usage policy is available. |
| Export | No | No list export contract requested. |
| Printing | No | Reference list, not a printable business document. |
| Empty without filters | Yes | CrudEmptyState with permitted create only. |
| No results | Yes | CrudEmptyState noResults and clearFilters when search or filters active. |
| Loading | Yes | CrudListStateView, skeleton and editor busy state. |
| Error / retry / stale | Yes | CrudListStateView, onRetry, refreshFailure; count absence does not fabricate numbers. |
| Refresh | Yes | PagedListCubit.refresh, stats refresh after successful mutation where applicable. |
| Branch/role access | Yes | Read authenticated through RLS; accounting.manage or finance.manage to write. FinanceMasterCubit.canManage; no branch. |
| Currency/units | No | No currency or amount. |
| Open detail | No | No separate detail; one route with kind query. |
| Detail identity / status | No | No standalone detail screen; identity and status shown in list rows, parent name when nested. |
| Detail sections / tabs | No | No detail-page section; use query-driven list view when applicable. |
| Related records / usage | No | No related child route. |
| Breadcrumb / back | Yes | One finance AppBreadcrumb helper with NavKeys.finance, current label and real parent identity/navigation for nested route; central visibility/back deferred. |
| Confirmation + dirty | Yes | Shared confirmation and EntityEditor lifecycle; no unconfirmed status mutation. |
| Entity selection | Yes | Existing payment reason picker and GL editor source; new financial-account lookup deferred. |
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
- Resolved: owner explicitly approved exceptional payment-reason card rows and deferred the financial-account filter. No additional filter will be invented.
- Delete remains disabled until the backend exposes an authoritative usage/canDelete contract and a safe delete operation; do not infer safety from the absence of a local child.

- Correction: see [finance template corrections](finance-template-corrections.md) for updated toolbar, row flow, breadcrumb and filter policy.
