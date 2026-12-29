import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/data/repositories/product_review_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_lifecycle_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/product_publish_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/services/review_evaluator.dart';
import 'package:accounting_software/app/localization/key_registry.dart';

class _Api implements IApiClient {
  int patchCount = 0;
  String? currentStatus;
  @override
  Future<ApiResult<T>> patch<T>(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    patchCount++;
    expect(queryParameters, {'id': 'eq.7', 'status': 'eq.draft'});
    expect(data, {'status': 'archived'});
    return ApiSuccess<T>(fromJsonList!(const []));
  }

  @override
  Future<ApiResult<T>> get<T>(
    AppEndpoint path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    expect(queryParameters, {'select': 'status', 'id': 'eq.7'});
    final rows = <Map<String, dynamic>>[
      if (currentStatus != null) {'status': currentStatus},
    ];
    return ApiSuccess<T>(fromJsonList!(rows));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ReviewRepository extends ProductReviewRepositoryImpl {
  _ReviewRepository(_Api api, this.itemState)
    : super(api, const ReviewEvaluator());
  final ReviewItemState itemState;

  @override
  Future<Either<Failure, ProductReviewSnapshot>> getReview(int productId) async =>
      Right(ProductReviewSnapshot(
        status: 'draft',
        updatedAt: DateTime.utc(2026, 12, 29),
        steps: [
          ReviewStep(code: 'basic', titleKey: 'basic', items: [
            ReviewItem(code: 'name', state: itemState),
          ]),
        ],
        missingRequired: const [],
        advisoryGaps: const [],
      ));
}

void main() {
  test('publish readiness failures preserve distinct messages and never write',
      () async {
    final api = _Api();
    for (final (state, key) in const [
      (ReviewItemState.unknown, ProductPublishFailureKeys.readinessNotLoaded),
      (ReviewItemState.blocking, ProductPublishFailureKeys.publishBlocked),
    ]) {
      final result = await _ReviewRepository(api, state).changeStatus(
        productId: 7,
        expectedStatus: 'draft',
        action: ProductLifecycleAction.publish,
      );
      expect(result.fold((f) => f, (_) => null),
          ValidationFailure(messageKey: key));
    }
    expect(api.patchCount, 0);
  });

  test('zero-row update distinguishes stale status from unconfirmed change',
      () async {
    final api = _Api();
    final repository = ProductReviewRepositoryImpl(api, const ReviewEvaluator());
    for (final (status, key) in const [
      ('published', ProductPublishFailureKeys.staleStatus),
      ('draft', ProductPublishFailureKeys.statusChangeNotConfirmed),
      (null, ProductPublishFailureKeys.statusChangeNotConfirmed),
    ]) {
      api.currentStatus = status;
      final result = await repository.changeStatus(
        productId: 7,
        expectedStatus: 'draft',
        action: ProductLifecycleAction.archive,
      );
      expect(result.fold((f) => f, (_) => null),
          UnexpectedFailure(messageKey: key));
    }
    expect(api.patchCount, 3);
  });

  test('the original translation IDs remain uniquely registered', () {
    for (final key in ProductPublishFailureKeys.values) {
      expect(key.key, 'cat02.publish.${key.name}');
      expect(allKeys.where((entry) => entry.key == key.key), [key]);
      expect(key.ar, isNotEmpty);
      expect(key.en, isNotEmpty);
    }
  });
}
