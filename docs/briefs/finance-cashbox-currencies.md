# Screen Design Brief — Cashbox currencies

- Route: `/finance/cashboxes/:id/currencies`; type: flat CRUD list (nested child where applicable).
- Reviewer: project owner; explicit decisions in PR #272, including amended filter rule. Implementation is covered by PR #273.
- References: [screen](../../lib/app/features/finance/cashboxes/presentation/pages/cashbox_currencies_page.dart) and [config](../../lib/app/features/finance/cashboxes/presentation/cashbox_currencies_list_config.dart); [data contract](../backend/DATA_MODEL.md), [filter study](../ui/screen_study_rules.md), [capabilities](../ui/screen_capabilities.md), [picker contract](../ui/entity_picker.md).
- Contract: cashbox_accounts: id,cashbox_id,currency_id,is_active; unique parent+currency; display currency name/code.
- Access: Parent lookup, CashboxAccess.canReadBranch; manage and operating branch for add/status; parent active for add; RLS.
- Exceptions: no screen-engine exception. Central breadcrumb/back and field visibility remain deferred Core studies.
- Owner decision: no filters, no stats, no selectable sort, only header count and add/status actions. Keep parent scope and deterministic backend pagination.

## Capability matrix

| Capability | Yes/No | Reason (one line) |
|---|---|---|
| Header count | Yes | CrudCapabilities.showCount; authorized query total; sufficient by itself for cashbox currencies. |
| Statistics/KPIs | No | No stats cards; count in header sufficient; no balances. |
| Search | No | CrudCapabilities.showSearch false; no search for bounded simple child collection; retain server pagination for correctness. |
| Filters / clear chips | No | No filters per owner, small collection; no cards or filter chips. |
| Sort | No | No user sort; deterministic existing currency name/id backend order. Empty selectable options and no table sort keys. |
| Paging / page-size | Yes | PagedListCubit, stable server id tie-break; keep pagination even when commonly small. |
| Table | Yes | CrudDataSection.columns, with status and relevant identity. |
| Cards | Yes | CrudDataSection.cardBuilder for mobile, with matching permitted actions. |
| Grid | No | Dense reference data; no visual grid renderer. |
| View switching | No | Single entity set; Table/Card mode is not a separate data view. |
| Central field visibility | No | No approved global field contract; [Core gap](../ui/core_gaps.md). |
| Mode persistence | Yes | ViewModeCubit + screenId; table/cards on supported widths. |
| Selection | No | No permitted bulk operation justifies row selection; bulkSelection false. |
| Bulk actions | No | Status actions are individually scoped and confirmed. |
| Add / quick create | Yes | showAddAction + existing EntityEditor; Add currency through CashboxCurrencyEditor if parent active + canWrite; no quick add. |
| Edit | No | No edit of linked currency identity: add/activate/deactivate only. |
| Duplicate | No | Unique cashbox+currency relation; another copy is invalid. |
| Delete | No | No backend delete. No unsupported action; canDelete only if backend supports deletion. |
| Archive / activate / deactivate | Yes | Existing row active state and confirmed toggle; no separate archive transition. |
| Per-row actions | Yes | AppRowActions; Add currency and activate/deactivate, row branch/cashbox ID safety. |
| Export | No | No list export contract requested. |
| Printing | No | Reference list, not a printable business document. |
| Empty without filters | Yes | CrudEmptyState with permitted create only. |
| No results | Yes | CrudEmptyState noResults and clearFilters when search or filters active. |
| Loading | Yes | CrudListStateView, skeleton and editor busy state. |
| Error / retry / stale | Yes | CrudListStateView, onRetry, refreshFailure; count absence does not fabricate numbers. |
| Refresh | Yes | PagedListCubit.refresh, no separate stats request on the child list. |
| Branch/role access | Yes | Parent lookup, CashboxAccess.canReadBranch; manage and operating branch for add/status; parent active for add; RLS. |
| Currency/units | Yes | Currency name/code required; no monetary amounts. |
| Open detail | No | Nested list, no row detail. |
| Detail identity / status | No | No standalone detail screen; identity and status shown in list rows, parent name when nested. |
| Detail sections / tabs | No | No detail-page section; use query-driven list view when applicable. |
| Related records / usage | No | Parent cashbox context; no further drill-down. |
| Breadcrumb / back | Yes | One finance AppBreadcrumb helper with NavKeys.finance, current label and real parent identity/navigation for nested route; central visibility/back deferred. |
| Confirmation + dirty | Yes | Shared confirmation and EntityEditor lifecycle; no unconfirmed status mutation. |
| Entity selection | Yes | Currency account is financial source; existing editor picker remains. |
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
