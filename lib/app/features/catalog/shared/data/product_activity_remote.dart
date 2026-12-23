import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import '../domain/product_activity.dart';
import '../domain/product_activity_repository.dart';

class ProductActivityRemote
    with RepositoryExecutor
    implements ProductActivityRepository {
  const ProductActivityRemote(this._api);
  final IApiClient _api;
  static const _endpoint = AppEndpoint('/rest/v1/rpc/get_product_activity');
  @override
  Future<Either<Failure, List<ProductActivity>>> load({
    required int productId,
    required Set<String> modules,
    Set<int>? variantIds,
    DateTime? from,
    DateTime? to,
    required bool capabilityAvailable,
    int? limit,
  }) => execute(() async {
    if (!capabilityAvailable) return const Left(PermissionFailure());
    return (await _api.post<List<ProductActivity>>(
      _endpoint,
      queryParameters: {
        'order': 'occurred_at.desc,event_id.desc',
        if (limit != null) 'limit': '$limit',
      },
      data: {
        'p_product': productId,
        'p_modules': modules.toList(),
        'p_variant_ids': variantIds?.toList(),
        'p_from': from?.toUtc().toIso8601String(),
        'p_to': to?.toUtc().toIso8601String(),
      },
      fromJsonList: (rows) => [
        for (final row in rows.cast<Map<String, dynamic>>())
          ProductActivity(
            module: row['module'] as String,
            eventId: row['event_id'] as String,
            batchId: row['batch_id'] as String?,
            scope: Map.unmodifiable(row['scope_json'] as Map),
            occurredAt: DateTime.parse(row['occurred_at'] as String),
            actorId: row['actor_id'] as String?,
            reason: row['reason'] as String?,
            variantCount: row['variant_count'] as int,
            changes: List.unmodifiable(
              (row['changes'] as List).map(
                (value) => Map<String, Object?>.from(value as Map),
              ),
            ),
          ),
      ],
    )).toEither();
  });
}
