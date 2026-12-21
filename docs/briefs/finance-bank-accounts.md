# Screen Design Brief — Bank accounts

- Route: `/finance/banks/:id/accounts`; type: flat CRUD list (nested child where applicable).
- Reviewer: project owner; explicit decisions in PR #272, including amended filter rule. Implementation in progress in feat/finance-batch2-a.
- References: [screen](../../lib/app/features/finance/banks/presentation/pages/bank_accounts_page.dart) and [config](../../lib/app/features/finance/banks/presentation/bank_accounts_list_config.dart); [data contract](../backend/DATA_MODEL.md), [filter study](../ui/screen_study_rules.md), [capabilities](../ui/screen_capabilities.md), [picker contract](../ui/entity_picker.md).
- Contract: bank_accounts: id,bank_id,branch_id nullable,currency_id,account_name,account_number nullable,is_active; unique bank_id+account_number.
- Access: BankAccess.readAccounts; finance.manage and global/operating branch for write; parent active to add; parent ID from route/RLS.
- Exceptions: no screen-engine exception. Central breadcrumb/back and field visibility remain deferred Core studies.
- Use only approved filters; no enum chips or raw dropdowns. Entity filter, where needed, uses currently readable owner source, stable IDs, clearable width and activeFilters. If no trusted server count omit that group; never fall back to page count.

## Capability matrix

| Capability | Yes/No | Reason (one line) |
|---|---|---|
| Header count | Yes | CrudCapabilities.showCount; authorized query total; sufficient by itself for cashbox currencies. |
| Statistics/KPIs | Yes | statsBuilder + ListStatsBar/StatItem, separate count Cubit, onMutated; Exact status counts scoped to parent ID/RLS, search/currency selection; no balance aggregate. |
| Search | Yes | PagedQuery.withSearch + PagedListCubit.searchChanged; Account name/number. |
| Filters / clear chips | Yes | Status count cards + clearable currency CoreEntityPickerField.fromSource from the currency owner's registered source; AppFieldWidth.medium and activeFilters removal. |
| Sort | Yes | CrudSortConfig and query mapping; account_name, currency code relation; stable ID; number remains searchable. |
| Paging / page-size | Yes | PagedListCubit, stable server id tie-break; keep pagination even when commonly small. |
| Table | Yes | CrudDataSection.columns, with status and relevant identity. |
| Cards | Yes | CrudDataSection.cardBuilder for mobile, with matching permitted actions. |
| Grid | No | Dense reference data; no visual grid renderer. |
| View switching | No | Single entity set; Table/Card mode is not a separate data view. |
| Central field visibility | No | No approved global field contract; [Core gap](../ui/core_gaps.md). |
| Mode persistence | Yes | ViewModeCubit + screenId; table/cards on supported widths. |
| Selection | No | No permitted bulk operation justifies row selection; bulkSelection false. |
| Bulk actions | No | Status actions are individually scoped and confirmed. |
| Add / quick create | Yes | Toolbar action uses BankAccountEditor only if parent is active and account write scope allows; no filter quick add. |
| Edit | Yes | BankAccountEditor original parent/source and branch guards. |
| Duplicate | No | Bank/account number uniqueness and branch/currency linkage make copying unsafe. |
| Delete | No | No supported deletion. No unsupported action; canDelete only if backend supports deletion. |
| Archive / activate / deactivate | Yes | Existing row active state and confirmed toggle; no separate archive transition. |
| Per-row actions | Yes | AppRowActions; Edit/status via canWriteAccount and parent scope; keep extraRowActions if inactive reactivation cannot be gated safely by Core. |
| Export | No | No list export contract requested. |
| Printing | No | Reference list, not a printable business document. |
| Empty without filters | Yes | CrudEmptyState with permitted create only. |
| No results | Yes | CrudEmptyState noResults and clearFilters when search or filters active. |
| Loading | Yes | CrudListStateView, skeleton and editor busy state. |
| Error / retry / stale | Yes | CrudListStateView, onRetry, refreshFailure; count absence does not fabricate numbers. |
| Refresh | Yes | PagedListCubit.refresh, stats refresh after successful mutation where applicable. |
| Branch/role access | Yes | BankAccess.readAccounts; finance.manage and global/operating branch for write; parent active to add; parent ID from route/RLS. |
| Currency/units | Yes | Currency code shown; filter by ID; no sums. |
| Open detail | No | Nested list, not row detail. |
| Detail identity / status | No | No standalone detail screen; identity and status shown in list rows, parent name when nested. |
| Detail sections / tabs | No | No detail-page section; use query-driven list view when applicable. |
| Related records / usage | No | Parent bank context only. |
| Breadcrumb / back | Yes | Local list configuration renders AppBreadcrumb with NavKeys.finance, Banks, and the loaded bank name; Banks returns to the parent list. |
| Confirmation + dirty | Yes | Shared confirmation and EntityEditor lifecycle; no unconfirmed status mutation. |
| Entity selection | Yes | Bank account is financial source; retain existing picker; currency owner source in filter. |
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

- Correction: see [finance template corrections](finance-template-corrections.md) for updated toolbar, row flow, breadcrumb and filter policy.
