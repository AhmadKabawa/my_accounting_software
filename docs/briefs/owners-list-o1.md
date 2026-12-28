# O1 — Screen Design Brief: الملاك والشركاء / Owners

Status: proposed, pre-Dart; base b22c81b. S36/S72. New flat CRUD list, not a second parties master.
Route /parties/owners; owner feature owns role identity owners.id; parties.id is a distinct foreign key. Stable screenId owners, route pageKey and rowId=owner.id; detail path carries owner.id.
Sources: [CRUD recipe](../ui/new_crud_feature_recipe.md), [card](../ui/templates/crud_list.md), [DATA_MODEL](../backend/DATA_MODEL.md#owners), [scenarios](../product/scenarios/08_finance.md).

## Data contract
- Read owners(id,party_id,ownership_percentage nullable numeric(8,4),is_active) and embedded parties(id,name,phone,party_type). Missing relation is unknown, never a fake name. owners read owner.transactions OR accounting.view; parties read parties.view independently; do not broaden RLS. Owner role is not branch-bound; branch switches only affect branch-dependent actions/history.
- List query: search on related name/phone before paging, status all/active/inactive, both name and percentage sorts plus id stable tie-break; explicit nulls ordering. Party name search/sort over many-to-one relation must be verified with actual PostgREST request before acceptance; no client page sorting or searching. If embed filtering/order unsupported, request read projection rather than fake capability.
- All/active/inactive are separate exact server counts for same authorized base dataset + search; status cards select/clear status; overall active percentage covers every authorized active owner, independent of status/page/search, clearly labeled. No server aggregate verified; unavailable if aggregate/coverage cannot be established or active percent missing. Recommend server exact sum with completeness flag, no page aggregation. Warn nonblocking if known total != 100; no assumed equal split.
- Add/edit via O2; activate/deactivate PATCH is_active on existing role with owner.transactions; no delete. Recheck access and owner identity before mutation; server uniqueness and RLS govern.

## Composition & capability decisions
Desktop: [breadcrumb/title + add] → [four equal KPI cards] → [search | status | sort | view] → [name | phone | type | % | status | icon actions] → [count / pages].
Phone: same order; KPIs wrap, search clearable, table becomes cards with name and status first; actions remain reachable.
Core: thin CrudListScreen / CrudListConfig + CrudDataSection, ListQueryStats/ListStatsBar.standard, PagedQuery/PagedListCubit, CrudFlowsConfig, AppRowActions. Table/cards yes; grid no (no photo); refresh/count/stats/search/clear/filters/sort yes; add yes when permitted; row detail/edit/status yes scoped; bulk/duplicate/delete/export/print/reordering no. No separate engine or exceptions.
Access: direct route and hub/sidebar apply owner read gate; management independent. Proposed Sidebar under finance / parties-related group (current sidebar has no parties root); parties hub also links it when accessible. Confirm navigation terminology with owner.
Default: all statuses, name ascending then ID; no assumed percentage.

## States and acceptance
Initial skeleton; refresh retains authorized rows; loading/unknown counts distinct from confirmed zero. No owners vs no results (clear filters); denied clears rows, error retry, partial hidden party identity explicitly unavailable. Equivalent permission refresh preserves editor state; changed scope cancels stale responses. AppKeys ar/en; no hardcoded styles; one page scroll.
Tests: query request/search/order/count and page invariance incl null and ties; duplicate handling; permissions, stale responses, branch refresh; 360/600/900/1200 RTL/LTR light/dark, loading/empty/no-results/denied/partial/error/readonly/busy; long labels and large text. Not run yet.
