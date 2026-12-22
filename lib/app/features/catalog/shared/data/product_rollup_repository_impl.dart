import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import '../domain/product_rollup_repository.dart';

class ProductRollupRepositoryImpl
    with RepositoryExecutor
    implements ProductRollupRepository {
  const ProductRollupRepositoryImpl(this._api, {required this.session});
  final IApiClient _api;
  final Object? Function() session;
  static const _endpoint = AppEndpoint('/rest/v1/rpc/get_product_rollups');
  static const maxBatch = 50;

  @override
  Future<Either<Failure, List<ProductRollup>>> get(
    Iterable<int> productIds,
    Set<ProductRollupMeasure> measures, {
    required int? branchId,
  }) => execute(() async {
    final owner = session();
    if (owner == null) return const Left(PermissionFailure());
    final ids = productIds.toSet().toList(growable: false);
    final output = <ProductRollup>[];
    if (measures.isEmpty) return Right(output);
    for (var start = 0; start < ids.length; start += maxBatch) {
      final batch = ids.skip(start).take(maxBatch).toSet();
      final response = await _api.post<List<ProductRollup>>(
        _endpoint,
        data: {
          'p_product_ids': batch.toList(),
          'p_measures': measures.map((measure) => measure.code).toList(),
          'p_branch': branchId,
        },
        fromJsonList: (rows) => [
          for (final row in rows.cast<Map<String, dynamic>>()) _parse(row),
        ],
      );
      if (!identical(owner, session())) return const Left(PermissionFailure());
      if (response is ApiFailure<List<ProductRollup>>)
        return response.toEither();
      final rows = (response as ApiSuccess<List<ProductRollup>>).data;
      if (rows.any(
        (row) =>
            !batch.contains(row.productId) || !measures.contains(row.measure),
      )) {
        return const Left(UnexpectedFailure());
      }
      output.addAll(rows);
    }
    return Right(List.unmodifiable(output));
  });

  static ProductRollup _parse(Map<String, dynamic> row) {
    Decimal? decimal(String key) =>
        row[key] == null ? null : Decimal.parse(row[key].toString());
    return ProductRollup(
      productId: row['product_id'] as int,
      measure: ProductRollupMeasure.values.firstWhere(
        (measure) => measure.code == row['measure'],
      ),
      currencyId: row['currency_id'] as int?,
      unitId: row['unit_id'] as int?,
      priceListId: row['price_list_id'] as int?,
      minimum: decimal('minimum'),
      maximum: decimal('maximum'),
      total: decimal('total'),
      distinctCount: row['distinct_count'] as int,
      missingCount: row['missing_count'] as int,
      variantCount: row['variant_count'] as int,
      outOfStockCount: row['out_of_stock_count'] as int,
    );
  }
}
