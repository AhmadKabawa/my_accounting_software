import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import '../domain/product_context.dart';
import '../domain/product_context_repository.dart';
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
  }) : _session = session {
    _subscription = sessionChanges.listen((_) => clear());
  }
  final IApiClient _api;
  final Object? Function() _session;
  late final StreamSubscription<Object?> _subscription;
  Object? _owner;
  int _revision = 0;
  final _entries = <int, Future<Either<Failure, ProductContext>>>{};
  @override
  Future<Either<Failure, ProductContext>> get(int productId) {
    final session = _session();
    if (!identical(_owner, session)) {
      clear();
      _owner = session;
    }
    if (session == null) return Future.value(const Left(PermissionFailure()));
    final version = _revision;
    return _entries.putIfAbsent(productId, () async {
      final result = await execute<ProductContext>(() async {
        final response = await _api.post<ProductContext>(
          ProductContextEndpoints.context,
          data: {'p_product': productId},
          fromJson: ProductContextModel.fromJson,
          requiresAuth: true,
        );
        if (!identical(_session(), session) || version != _revision) {
          return const Left(PermissionFailure());
        }
        return response.toEither();
      });
      if (result.isLeft() && version == _revision) _entries.remove(productId);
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
