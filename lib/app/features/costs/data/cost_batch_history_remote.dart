import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import '../domain/cost_adjustment.dart';
import 'costs_endpoints.dart';

/// Cursor traversal, not grouping raw paginated variant adjustments locally.
class CostBatchHistoryRemote {
  const CostBatchHistoryRemote(this._api);
  final IApiClient _api;

  Future<ApiResult<PaginatedResult<CostAdjustment>>> load({
    required int page,
    required int pageSize,
    required int? productId,
    DateTime? from,
    DateTime? to,
  }) async {
    final size = AppConfig.resolvePageSize(pageSize);
    final filters = {
      'p_product': productId,
      'p_from': from?.toUtc().toIso8601String(),
      'p_to': to?.toUtc().toIso8601String(),
    };
    final count = await _api.post<int>(
      CostsEndpoints.adjustmentBatchCount,
      data: filters,
      fromJsonList: (rows) => (rows.single as Map)['total_count'] as int,
    );
    if (count is ApiFailure<int>) return ApiFailure(count.exception);
    final total = (count as ApiSuccess<int>).data;
    if (total == 0 || (page - 1) * size >= total) {
      return ApiSuccess(
        PaginatedResult(
          items: const [],
          totalCount: total,
          currentPage: page,
          totalPages: (total / size).ceil(),
        ),
      );
    }
    int? cursor;
    List<CostAdjustment> result = const [];
    for (var index = 1; index <= page; index++) {
      final rows = await _api.post<List<CostAdjustment>>(
        CostsEndpoints.adjustmentBatches,
        data: {...filters, 'p_limit': size, 'p_cursor': cursor},
        fromJsonList: (rows) => rows
            .cast<Map<String, dynamic>>()
            .map(CostAdjustment.fromBatch)
            .toList(),
      );
      if (rows is ApiFailure<List<CostAdjustment>>)
        return ApiFailure(rows.exception);
      result = (rows as ApiSuccess<List<CostAdjustment>>).data;
      if (result.isEmpty) break;
      cursor = result.last.id;
    }
    return ApiSuccess(
      PaginatedResult(
        items: result,
        totalCount: total,
        currentPage: page,
        totalPages: (total / size).ceil(),
      ),
    );
  }
}
