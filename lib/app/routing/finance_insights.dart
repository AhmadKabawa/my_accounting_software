import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';
import 'package:accounting_software/app/features/home/presentation/model/dashboard_plan.dart';
import 'package:accounting_software/app/features/finance/presentation/finance_overview_screen.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/finance_report.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/insight_board.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/insights_cubit.dart';
import 'package:accounting_software/app/routing/dashboard_plan.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/finance/insights/data/branch_insights.dart';
import 'package:accounting_software/app/features/finance/insights/domain/insight.dart';
import 'package:accounting_software/app/features/finance/insights/domain/insight_scope.dart';
import 'package:accounting_software/app/features/reports/data/reports_repository_impl.dart';
import 'package:accounting_software/app/features/reports/domain/report_query.dart';
import 'package:accounting_software/app/features/reports/domain/report_scope.dart';
import 'package:accounting_software/app/features/reports/domain/reports_repository.dart';

InsightSource createInsights(InsightScope scope) {
  final api = sl<IApiClient>();
  final reports = ReportsRepositoryImpl(api);
  return BranchInsights(
    scope, api,
    (topic, period, active) =>
        reportBreakdown(reports, scope, topic, period, active),
  );
}

/// Adapt D1 at the composition root. Never total an incomplete page or
/// a report that changed group count during the read.
Future<Breakdown> reportBreakdown(
  ReportsRepository repository,
  InsightScope scope,
  Topic topic,
  Window period,
  bool Function() active,
) async {
  final valuation = topic == Topic.valuation;
  final type = valuation ? ReportType.valuation
      : scope.costs ? ReportType.profit : ReportType.sales;
  final query = ReportQuery(
    from: period.start, through: period.end, branchId: scope.branch.id,
    type: type, pageSize: 100,
  );
  if (!scope.topics.contains(topic) || !ReportScope(scope.snapshot).allows(query)) {
    throw StateError('Report access');
  }
  final seen = <Object>{};
  final rows = <Entry>[];
  final missing = <(DateTime, Measure)>{};
  int? count, missingCount;
  var foundMissing = 0;
  for (var page = 1; active(); page++) {
    final result = await repository.read(query.withPage(page));
    final data = result.fold((_) => throw StateError('D1'), (v) => v);
    count ??= data.totalCount;
    missingCount ??= data.incompleteCount;
    if (!active() || data.totalCount != count || data.currentPage != page ||
        data.incompleteCount != missingCount || data.isFromCache || !data.totalIsExact) {
      throw const FormatException();
    }
    for (final row in data.items) {
      if (row.branchId != scope.branch.id || !seen.add(row.identity) ||
          (valuation && row.incomplete != 0)) {
        throw const FormatException();
      }
      if (row.incomplete > 0) foundMissing++;
      if (valuation) {
        final warehouse = scope.warehouses[row.warehouseId];
        if (warehouse == null) throw const FormatException();
        rows.add(Entry.money(Measure.valuation, row.valuation!, label: warehouse));
      } else {
        final day = row.day!;
        if (!period.contains(day)) throw const FormatException();
        if (row.net == null) {
          missing.add((day, Measure.sales));
        } else {
          rows.add(Entry.money(Measure.sales, row.net!, day: day));
        }
        if (scope.costs) {
          if (row.profit == null || row.net == null) {
            missing.add((day, Measure.margin));
          } else {
            rows.add(Entry.money(Measure.margin, row.profit!, day: day));
          }
        }
      }
    }
    if (seen.length == count) {
      if (foundMissing != missingCount) throw const FormatException();
      // Keep complete days for drill-down, never sum a partial day or period.
      return Breakdown(
        rows.where((row) => !missing.contains((row.day, row.measure))).toList(),
        incomplete: {for (final item in missing) item.$2},
      );
    }
    if (seen.length > count || data.items.length != query.pageSize ||
        !data.hasNextPage) {
      throw const FormatException();
    }
  }
  throw StateError('Outdated report');
}


InsightScope? _scope(AccessCubit access) {
  final state = access.state;
  if (!state.isReady || state.snapshot == null) return null;
  return InsightScope.resolve(state.snapshot!, state.selectedBranchId);
}

Widget financeLanding(BuildContext context) {
  final scope = _scope(context.watch<AccessCubit>());
  if (scope == null) return const FinanceOverviewScreen();
  return FinanceReport(
    key: ValueKey((scope.snapshot, scope.branch.id)),
    scope: scope,
    create: createInsights,
  );
}

DashboardPlan? dashboardWithFinance(AccessCubit access, List<RouteItem> routes) {
  final plan = buildDashboardPlan(access, routes);
  final scope = _scope(access);
  if (plan == null || scope == null || !access.canAny([
    Permissions.finance.view, Permissions.finance.manage,
    Permissions.accounting.view,
  ]) || !routes.any((r) => r.path == FinanceRoutes.overview.path)) {
    return plan;
  }
  final topics = scope.topics.where((topic) =>
      topic != Topic.valuation && topic != Topic.movement).take(4).toList();
  if (topics.isEmpty) return plan;
  return DashboardPlan(
    scope: plan.scope,
    branchName: plan.branchName,
    indicators: plan.indicators,
    tasks: plan.tasks,
    summary: (window, asOf) => BlocProvider(
      key: ValueKey((scope.snapshot, scope.branch.id, window.start, window.end, asOf)),
      create: (_) => InsightsCubit(
        createInsights(scope), topics, Window(window.start, window.end), null,
      )..refresh(),
      child: InsightBoard(compact: true, branch: scope.branch.id),
    ),
  );
}
