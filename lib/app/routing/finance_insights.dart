import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balances_repository.dart';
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
    scope, api, sl<BalancesRepository>(),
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
  int? count;
  for (var page = 1; active(); page++) {
    final result = await repository.read(query.withPage(page));
    final data = result.fold((_) => throw StateError('D1'), (v) => v);
    count ??= data.totalCount;
    if (!active() || data.totalCount != count || data.currentPage != page ||
        data.incompleteCount != 0 || data.isFromCache || !data.totalIsExact) {
      throw const FormatException();
    }
    for (final row in data.items) {
      if (row.branchId != scope.branch.id || !seen.add(row.identity) ||
          row.incomplete != 0) {
        throw const FormatException();
      }
      if (valuation) {
        final warehouse = scope.warehouses[row.warehouseId];
        if (warehouse == null) throw const FormatException();
        rows.add(Entry.money(Measure.valuation, row.valuation!, label: warehouse));
      } else {
        final day = row.day!;
        if (!period.contains(day)) throw const FormatException();
        rows.add(Entry.money(Measure.sales, row.net!, day: day));
        if (scope.costs) rows.add(Entry.money(Measure.margin, row.profit!, day: day));
      }
    }
    if (seen.length == count) return Breakdown(rows);
    if (seen.length > count || data.items.length != query.pageSize ||
        !data.hasNextPage) {
      throw const FormatException();
    }
  }
  throw StateError('Outdated report');
}
