import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import '../domain/product_context.dart';
import '../domain/product_context_repository.dart';
import '../domain/product_rollup_repository.dart';
import 'product_context_endpoints.dart';
import 'product_context_model.dart';

/// Cache successful and in-flight requests only within the current access
/// snapshot. A session/branch/permission refresh invalidates sensitive data.
class ProductContextRepositoryImpl
    with RepositoryExecutor
    implements ProductContextRepository {
  ProductContextRepositoryImpl(
    this._api, {
    required Object? Function() session,
    required Stream<Object?> sessionChanges,
    ProductRollupRepository? rollupFallback,
  }) : _session = session,
       _rollupFallback = rollupFallback {
    _subscription = sessionChanges.listen((_) => clear());
  }
  final IApiClient _api;
  final Object? Function() _session;
  final ProductRollupRepository? _rollupFallback;
  late final StreamSubscription<Object?> _subscription;
  Object? _owner;
  int _revision = 0;
  final _entries =
      <(int, bool, int?), Future<Either<Failure, ProductContext>>>{};

  @override
  Future<Either<Failure, ProductContext>> get(int productId) =>
      _get(productId, false, null);

  @override
  Future<Either<Failure, ProductContext>> getWithRollups(
    int productId, {
    required int? branchId,
  }) => _get(productId, true, branchId);

  Future<Either<Failure, ProductContext>> _get(
    int productId,
    bool withRollups,
    int? branchId,
  ) {
    final session = _session();
    if (!identical(_owner, session)) {
      clear();
      _owner = session;
    }
    if (session == null) return Future.value(const Left(PermissionFailure()));
    final version = _revision;
    final request = (productId, withRollups, branchId);
    return _entries.putIfAbsent(request, () async {
      final result = await execute<ProductContext>(() async {
        final response = await _api.post<ProductContext>(
          ProductContextEndpoints.context,
          data: {
            'p_product': productId,
            if (withRollups) 'p_rollup_branch': branchId,
          },
          fromJson: ProductContextModel.fromJson,
          requiresAuth: true,
        );
        if (!identical(_session(), session) || version != _revision) {
          return const Left(PermissionFailure());
        }
        final fallback = _rollupFallback;
        if (response case ApiFailure<ProductContext>(
          exception: ApiException(errorCode: 'PGRST202'),
        ) when withRollups && fallback != null) {
          final context = await get(productId);
          if (!identical(_session(), session) || version != _revision) {
            return const Left(PermissionFailure());
          }
          final combined = await context
              .fold<Future<Either<Failure, ProductContext>>>(
                (failure) async => Left(failure),
                (product) async {
                  if (product.id != productId)
                    return const Left(UnexpectedFailure());
                  final rollups = await fallback.get(
                    [productId],
                    const {
                      ProductRollupMeasure.price,
                      ProductRollupMeasure.quantity,
                      ProductRollupMeasure.averageCost,
                    },
                    branchId: branchId,
                  );
                  return rollups.map(product.withRollups);
                },
              );
          if (!identical(_session(), session) || version != _revision) {
            return const Left(PermissionFailure());
          }
          return combined;
        }
        return response.toEither();
      });
      if (result.isLeft() && version == _revision) _entries.remove(request);
      return result;
    });
  }

  @override
  void invalidate(int productId) {
    _revision++;
    _entries.clear();
  }

  @override
  void clear() {
    _revision++;
    _entries.clear();
    _owner = null;
  }

  Future<void> dispose() => _subscription.cancel();
}
