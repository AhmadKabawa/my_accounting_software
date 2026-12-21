# Screen Design Brief — Financial accounts

- Route: `/finance/accounts`; type: flat CRUD list (nested child where applicable).
- Reviewer: project owner; explicit decisions in PR #272, including amended filter rule. Implementation completed on PR #273 (Draft).
- References: [screen](../../lib/app/features/finance/financial_accounts/presentation/pages/financial_accounts_page.dart) and [config](../../lib/app/features/finance/financial_accounts/presentation/financial_accounts_list_config.dart); [data contract](../backend/DATA_MODEL.md), [filter study](../ui/screen_study_rules.md), [capabilities](../ui/screen_capabilities.md), [picker contract](../ui/entity_picker.md).
- Contract: financial_accounts: id,name,type,currency_id,branch_id,cashbox_account_id/bank_account_id (exclusive and unique),gl_account_id,is_active; v_financial_account_balances per account.
- Access: FinancialAccountAccess.read, manage finance.manage and canWrite(branch); seeBalances separate; backend RLS and guard.
- Exceptions: no screen-engine exception. Central breadcrumb/back and field visibility remain deferred Core studies.
- Duplicate policy (No): id/name generated or entered; type and source require new validated selection; currency, branch derived from fresh source; GL mapping requires fresh review; historical amounts/balances are never copied. Both bank_account_id and cashbox_account_id are unique, and no financial_accounts.code exists (see DATA_MODEL). Do not offer unsafe duplicate.

## Capability matrix

| Capability | Yes/No | Reason (one line) |
|---|---|---|
| Header count | Yes | CrudCapabilities.showCount; authorized query total; sufficient by itself for cashbox currencies. |
| Statistics/KPIs | Yes | statsBuilder + ListStatsBar/StatItem, separate count Cubit, onMutated; Exact status/type totals from independent server-paginated queries, stale responses ignored and failures shown unavailable; independent from balance requests; no cross-currency totals. |
| Search | Yes | PagedQuery.withSearch + PagedListCubit.searchChanged; Name search. |
| Filters / clear chips | Yes | statsBuilder/selectedFilter and filterControls/activeFilters as applicable; Status + type cards (CASH/BANK), real counts for both; no branch selector requested, do not duplicate filter chips. |
| Sort | Yes | CrudSortConfig and query mapping; name and type only: financial_accounts has no account code; no fictitious code sort. |
| Paging / page-size | Yes | PagedListCubit, stable server id tie-break; keep pagination even when commonly small. |
| Table | Yes | CrudDataSection.columns, with status and relevant identity. |
| Cards | Yes | CrudDataSection.cardBuilder for mobile, with matching permitted actions. |
| Grid | No | Dense reference data; no visual grid renderer. |
| View switching | No | Single entity set; Table/Card mode is not a separate data view. |
| Central field visibility | No | No approved global field contract; [Core gap](../ui/core_gaps.md). |
| Mode persistence | Yes | ViewModeCubit + screenId; table/cards on supported widths. |
| Selection | No | No permitted bulk operation justifies row selection; bulkSelection false. |
| Bulk actions | No | Status actions are individually scoped and confirmed. |
| Add / quick create | Yes | showAddAction + existing EntityEditor; FinancialAccountEditor with existing fresh source selection; no quick add in filter. |
| Edit | Yes | Source identity immutable; edit name/GL according to guard and branch access. |
| Duplicate | No | Unique source constraints; no independent account code; do not copy source, GL relation or balances. New account needs a fresh unique source and reviewed GL mapping. |
| Delete | No | No delete supported. No unsupported action; canDelete only if backend supports deletion. |
| Archive / activate / deactivate | Yes | Existing row active state and confirmed toggle; no separate archive transition. |
| Per-row actions | Yes | AppRowActions; Edit/status guarded by canWrite; retain extraRowActions if inactive activation scope is not expressible in Core. |
| Export | No | No list export contract requested. |
| Printing | No | Reference list, not a printable business document. |
| Empty without filters | Yes | CrudEmptyState with permitted create only. |
| No results | Yes | CrudEmptyState noResults and clearFilters when search or filters active. |
| Loading | Yes | CrudListStateView, skeleton and editor busy state. |
| Error / retry / stale | Yes | CrudListStateView, onRetry, refreshFailure; count absence does not fabricate numbers. |
| Refresh | Yes | PagedListCubit.refresh, stats refresh after successful mutation where applicable. |
| Branch/role access | Yes | FinancialAccountAccess.read, manage finance.manage and canWrite(branch); seeBalances separate; backend RLS and guard. |
| Currency/units | Yes | Display existing per-account balance only with seeBalances; currency code and amount formatter. |
| Open detail | No | No separate detail needed. |
| Detail identity / status | No | No standalone detail screen; identity and status shown in list rows, parent name when nested. |
| Detail sections / tabs | No | No detail-page section; use query-driven list view when applicable. |
| Related records / usage | No | No other child route. |
| Breadcrumb / back | Yes | One finance AppBreadcrumb helper with NavKeys.finance, current label and real parent identity/navigation for nested route; central visibility/back deferred. |
| Confirmation + dirty | Yes | Shared confirmation and EntityEditor lifecycle; no unconfirmed status mutation. |
| Entity selection | Yes | Financial account used by payments and expenses; preserve existing source and GL lookup contracts. |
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
