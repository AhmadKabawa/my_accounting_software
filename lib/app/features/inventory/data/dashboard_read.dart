import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/inventory/domain/inventory_dashboard.dart';

class DashboardRead implements StockReader {
  const DashboardRead(this.api);
  final IApiClient api;
  @override
  Future<StockReport?> dashboard({
    required int branch,
    required List<int> ids,
    required StockSection section,
    required void Function(void Function()) registerCancel,
    required int days,
    required int offset,
    StockMetric? metric,
  }) async {
    final token = CancelToken();
    registerCancel(token.cancel);
    final now = DateTime.now();
    final result = await api.post<StockReport>(
      const AppEndpoint('/rest/v1/rpc/get_inventory_dashboard'),
      cancelToken: token,
      data: {
        'p_query': {
          'branch_id': branch,
          'warehouse_ids': ids,
          'section': section.name,
          if (metric != null) 'metric': metric.name,
          'limit': metric == null ? 6 : 20,
          'offset': offset,
          if (section == StockSection.activity) ...{
            'from': DateTime(
              now.year,
              now.month,
              now.day - days + 1,
            ).toUtc().toIso8601String(),
            'until': now.toUtc().toIso8601String(),
          },
        },
      },
      fromJson: (json) => StockReport(json, branch, ids, section),
    );
    return result.toEither().fold((_) => null, (report) => report);
  }
}
