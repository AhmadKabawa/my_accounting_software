import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import '../domain/product_reorder_policy.dart';
import '../domain/product_reorder_repository.dart';

class ProductReorderPolicyRepository implements ProductReorderRepository {
  const ProductReorderPolicyRepository(this.api);

  final IApiClient api;

  @override
  Future<Either<Failure, ProductReorderPolicy>> load(
    int productId, {
    int? warehouseId,
  }) async {
    final result = await api.post<Map<String, dynamic>>(
      const AppEndpoint('/rest/v1/rpc/get_product_reorder_policy'),
      data: {
        'p_query': {'product_id': productId, 'warehouse_id': ?warehouseId},
      },
      fromJson: (json) => json,
    );
    return _supported(result).flatMap((json) {
      try {
        final policy = ProductReorderPolicy.fromJson(json);
        return policy.productId == productId &&
                policy.warehouseId == warehouseId
            ? Right(policy)
            : const Left(UnexpectedFailure());
      } on FormatException {
        return const Left(UnexpectedFailure());
      } on TypeError {
        return const Left(UnexpectedFailure());
      }
    });
  }

  @override
  Future<Either<Failure, ProductReorderReceipt>> save(
    ProductReorderUpdate update,
  ) async {
    final result = await api.post<Map<String, dynamic>>(
      const AppEndpoint('/rest/v1/rpc/save_product_reorder_policy'),
      data: {'p_request': update.payload},
      fromJson: (json) => json,
    );
    return _supported(result, write: true).flatMap((json) {
      if (json['product_id'] != update.productId) {
        return const Left(UnexpectedFailure());
      }
      try {
        return Right((
          affectedWarehouses: json['affected_warehouse_count'] as int,
          affectedVariants: json['affected_variant_count'] as int,
          preservedOverrides: json['preserved_override_count'] as int,
          skippedWarehouses: (json['skipped'] as List).length,
        ));
      } on TypeError {
        return const Left(UnexpectedFailure());
      }
    });
  }

  Either<Failure, Map<String, dynamic>> _supported(
    ApiResult<Map<String, dynamic>> result, {
    bool write = false,
  }) => switch (result) {
    ApiSuccess(data: final json) when json['version'] != 1 =>
      write ? const Left(UnexpectedFailure()) : const Left(NotFoundFailure()),
    ApiFailure(exception: ApiException(errorCode: 'PGRST202')) => const Left(
      NotFoundFailure(),
    ),
    _ => result.toEither(),
  };
}
