import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_lifecycle_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/repositories/product_review_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/services/review_evaluator.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/product_publish_failure_keys.dart';

typedef _Rows = List<Map<String, dynamic>>;

class ProductReviewRepositoryImpl implements ProductReviewRepository {
  const ProductReviewRepositoryImpl(this._api, this._evaluator);
  final IApiClient _api;
  final ReviewEvaluator _evaluator;

  Future<_Rows?> _get(String table, Map<String, dynamic> query) async {
    try {
      final result = await _api.get<_Rows>(
        AppEndpoint('/rest/v1/$table'),
        queryParameters: query,
        fromJsonList: (rows) =>
            rows.whereType<Map<String, dynamic>>().toList(growable: false),
        requiresAuth: true,
      );
      return result.when(success: (rows) => rows, failure: (_) => null);
    } catch (_) {
      return null;
    }
  }

  Future<_Rows?> _missing(int productId) async {
    try {
      final result = await _api.post<_Rows>(
        const AppEndpoint('/rest/v1/rpc/product_missing_required'),
        data: {'p_product': productId},
        fromJsonList: (rows) =>
            rows.whereType<Map<String, dynamic>>().toList(growable: false),
        requiresAuth: true,
      );
      return result.when(success: (rows) => rows, failure: (_) => null);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Either<Failure, ProductReviewSnapshot>> getReview(
    int productId,
  ) async {
    final requests = await Future.wait<_Rows?>([
      _get('products', {
        'select': 'id,name,product_type_id,status,updated_at',
        'id': 'eq.$productId',
      }),
      _get('product_categories', {
        'select': 'category_id',
        'product_id': 'eq.$productId',
        'is_primary': 'eq.true',
      }),
      _get('product_genders', {
        'select': 'gender_id',
        'product_id': 'eq.$productId',
      }),
      _get('product_colors', {'select': 'id', 'product_id': 'eq.$productId'}),
      _get('product_sizes', {
        'select': 'size_id',
        'product_id': 'eq.$productId',
      }),
      _get('product_variants', {
        'select': 'id,is_active',
        'product_id': 'eq.$productId',
      }),
      _get('product_images', {
        'select': 'id',
        'product_id': 'eq.$productId',
        'is_primary': 'eq.true',
      }),
      _missing(productId),
    ]);
    final productRows = requests[0];
    if (productRows == null) return const Left(UnexpectedFailure());
    if (productRows.isEmpty) return const Left(NotFoundFailure());
    final product = productRows.first;
    final activeIds = (requests[5] ?? const [])
        .where((row) => row['is_active'] == true)
        .map((row) => row['id'])
        .whereType<int>()
        .toList(growable: false);
    final variantFilter = activeIds.isEmpty
        ? 'in.(-1)'
        : 'in.(${activeIds.join(',')})';
    final related = await Future.wait<_Rows?>([
      _get('barcodes', {
        'select': 'id,variant_id',
        'variant_id': variantFilter,
        'is_active': 'eq.true',
      }),
      _get('v_variant_list_prices', {
        'select': 'variant_id',
        'variant_id': variantFilter,
        'is_current': 'eq.true',
      }),
    ]);
    final barcodeRows = related[0];
    final priceRows = related[1];
    final missingRows = requests[7];
    final missing = missingRows
        ?.map(
          (row) => MissingRequiredItem(
            kind: row['kind'] == 'option_set'
                ? ReviewMissingKind.optionSet
                : ReviewMissingKind.attribute,
            itemId: (row['item_id'] as num?)?.toInt() ?? 0,
            name: row['name']?.toString() ?? '',
          ),
        )
        .toList(growable: false);
    final activeWithBarcode = barcodeRows
        ?.map((row) => row['variant_id'])
        .toSet();
    final activeWithPrice = priceRows?.map((row) => row['variant_id']).toSet();
    final updatedAt = DateTime.tryParse(
      product['updated_at']?.toString() ?? '',
    );
    if (updatedAt == null) return const Left(UnexpectedFailure());
    return Right(
      _evaluator.evaluate(
        ProductReviewFacts(
          status: product['status']?.toString() ?? 'unknown',
          updatedAt: updatedAt,
          namePresent: product['name']?.toString().trim().isNotEmpty,
          productTypePresent: product['product_type_id'] != null,
          primaryCategoryPresent: requests[1] == null
              ? null
              : requests[1]!.isNotEmpty,
          genderCount: requests[2]?.length,
          missingRequired: missing,
          colorCount: requests[3]?.length,
          sizeCount: requests[4]?.length,
          activeVariantCount: requests[5] == null ? null : activeIds.length,
          activeVariantsWithoutBarcode: activeWithBarcode == null
              ? null
              : activeIds.where((id) => !activeWithBarcode.contains(id)).length,
          primaryImagePresent: requests[6] == null
              ? null
              : requests[6]!.isNotEmpty,
          activeVariantsWithoutPrice: activeWithPrice == null
              ? null
              : activeIds.where((id) => !activeWithPrice.contains(id)).length,
        ),
      ),
    );
  }

  @override
  Future<Either<Failure, ProductReviewSnapshot>> changeStatus({
    required int productId,
    required String expectedStatus,
    required ProductLifecycleAction action,
  }) async {
    final target = ProductLifecycleTransition.targetStatus(
      expectedStatus,
      action,
    );
    if (target == null) return const Left(ValidationFailure());
    if (action == ProductLifecycleAction.publish) {
      final readiness = await getReview(productId);
      final blocked = readiness.fold<Failure?>(
        (failure) => failure,
        (snapshot) => snapshot.canPublish
            ? null
            : ValidationFailure(
                messageKey: snapshot.hasUnknownBlockingItems
                    ? ProductPublishFailureKeys.readinessNotLoaded
                    : ProductPublishFailureKeys.publishBlocked,
              ),
      );
      if (blocked != null) return Left(blocked);
    }
    try {
      final result = await _api.patch<_Rows>(
        const AppEndpoint('/rest/v1/products'),
        queryParameters: {
          'id': 'eq.$productId',
          'status': 'eq.$expectedStatus',
        },
        data: {'status': target},
        options: Options(headers: {'Prefer': 'return=representation'}),
        fromJsonList: (rows) =>
            rows.whereType<Map<String, dynamic>>().toList(growable: false),
        requiresAuth: true,
      );
      final rows = result.when(success: (value) => value, failure: (_) => null);
      if (rows == null)
        return result.toEither().fold(
          Left.new,
          (_) => const Left(UnexpectedFailure()),
        );
      if (rows.isEmpty) {
        // PostgREST can return an empty representation when RLS filters UPDATE.
        // Re-read the visible status before claiming an optimistic-concurrency conflict.
        final currentRows = await _get('products', {
          'select': 'status',
          'id': 'eq.$productId',
        });
        if (currentRows != null &&
            currentRows.isNotEmpty &&
            currentRows.first['status']?.toString() != expectedStatus) {
          return Left(
            UnexpectedFailure(messageKey: ProductPublishFailureKeys.staleStatus),
          );
        }
        // A zero-row UPDATE is ambiguous when the caller's write permission
        // was revoked during the session. Never report a false stale-status error.
        return Left(
          UnexpectedFailure(
            messageKey: ProductPublishFailureKeys.statusChangeNotConfirmed,
          ),
        );
      }
      return getReview(productId);
    } catch (_) {
      return const Left(UnexpectedFailure());
    }
  }
}
