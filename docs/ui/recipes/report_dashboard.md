# Recipe — report / dashboard

[Classify](../screen_type_decision.md) · [Complete the Brief](../screen_capabilities.md) · [Layout](../layout_rules.md) · [Template card](../templates/report_dashboard.md)

## Required

- [ ] Define the question each metric answers, authoritative source, time range/timezone, branch/currency/unit, aggregation and permission; derive via domain/use case. No invented totals or cross-currency sums.
- [ ] Use DashboardTemplate for role-filtered navigation/summary cards; it applies the AppPageBody-equivalent cap while retaining its own GridView scroll; use AppPageBody + AppPageHeader, AppCard and ListStatsBar/AppDataTable for report composition. Dedicated report layout not present in Core; log recurring gap.
- [ ] Display scope and metric labels/units, results, loading/error/retry/no data as distinct states; clarify freshness where relevant. Role-filter cards before supplying them to DashboardTemplate.
- [ ] Support readable narrow layout and accessible metric values. Use meaningful card count and visual priority; no decorative KPIs or chart with no decision supported.
- [ ] Verify aggregate against authorized backend response and time/currency scope, plus visual states and route permissions.

## Optional

- Period, branch, filters or comparisons only if needed; clear filters and sync displayed totals. Add drill-down, export/print only if legitimate and authorized. Visual charts only if correct shared capability exists; otherwise log requirement as gap, do not assume a chart widget.

## Prohibited

- CRUD add/edit/duplicate on aggregate figures; duplicating dashboard/report engine, mixing balances across currencies or leaking counts of unseen records.

## Evidence

[HomeScreen](../../../lib/app/features/home/presentation/pages/home_screen.dart) uses DashboardTemplate with an empty production indicator set until authoritative metric data exists. Module navigation is owned by the shell, not the dashboard.
