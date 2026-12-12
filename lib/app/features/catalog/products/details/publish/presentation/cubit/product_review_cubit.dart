import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_lifecycle_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/use_cases/get_product_review_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/use_cases/change_product_status_use_case.dart';

sealed class ProductReviewState extends Equatable {
  const ProductReviewState();
  @override
  List<Object?> get props => [];
}
class ProductReviewLoading extends ProductReviewState { const ProductReviewLoading(); }
class ProductReviewLoaded extends ProductReviewState {
  const ProductReviewLoaded(this.snapshot, {this.notice});
  final ProductReviewSnapshot snapshot;
  final Failure? notice;
  @override
  List<Object?> get props => [snapshot, notice];
}
class ProductReviewError extends ProductReviewState {
  const ProductReviewError(this.failure);
  final Failure failure;
  @override
  List<Object?> get props => [failure];
}
class ProductReviewProcessing extends ProductReviewState {
  const ProductReviewProcessing(this.snapshot, this.action);
  final ProductReviewSnapshot snapshot;
  final ProductLifecycleAction action;
  @override
  List<Object?> get props => [snapshot, action];
}

class ProductReviewCubit extends Cubit<ProductReviewState> {
  ProductReviewCubit({required int productId, required GetProductReviewUseCase getReview, required ChangeProductStatusUseCase changeStatus, ProductPricingRepository? productPricing, AccessCubit? accessCubit})
      : _productId = productId, _getReview = getReview, _changeStatus = changeStatus,
        _productPricing = productPricing, _accessCubit = accessCubit,
        super(const ProductReviewLoading());
  final int _productId;
  final GetProductReviewUseCase _getReview;
  final ChangeProductStatusUseCase _changeStatus;
  final ProductPricingRepository? _productPricing;
  final AccessCubit? _accessCubit;
  bool _processing = false;

  Future<void> load() async {
    if (_processing || isClosed) return;
    emit(const ProductReviewLoading());
    final result = await _getReview(_productId);
    if (isClosed) return;
    await result.fold<Future<void>>(
      (failure) async => emit(ProductReviewError(failure)),
      (snapshot) async => emit(ProductReviewLoaded(await _withPricingAdvisories(snapshot))),
    );
  }
  Future<void> retry() => load();

  Future<ProductReviewSnapshot> _withPricingAdvisories(ProductReviewSnapshot snapshot) async {
    final productPricing = _productPricing;
    if (productPricing == null) return snapshot;
    try {
      final listsResult = await productPricing.getActivePriceLists();
      if (isClosed) return snapshot;
      final lists = listsResult.fold((_) => <ProductPricingPriceList>[], (items) => items);
      if (lists.isEmpty) return snapshot;
      final list = lists.firstWhere(
        (item) => item.isDefault,
        orElse: () => lists.first,
      );
      final rowsResult = await productPricing.getProductPricing(_productId, list.id);
      if (isClosed) return snapshot;
      return rowsResult.fold((_) => snapshot, (rows) {
        final advisories = List<String>.of(snapshot.advisoryGaps);
        if (rows.any((row) => row.effectivePrice == null) &&
            !advisories.contains('variants_without_price')) {
          advisories.add('variants_without_price');
        }
        final canViewCosts = (_accessCubit?.can(const Permission('costs.view')) ?? false) || (_accessCubit?.can(const Permission('costs.manage')) ?? false);
        if (canViewCosts &&
            rows.any((row) => row.averageCost == null && row.lastPurchaseCost == null) &&
            !advisories.contains('variants_without_cost')) {
          advisories.add('variants_without_cost');
        }
        return ProductReviewSnapshot(
          status: snapshot.status,
          updatedAt: snapshot.updatedAt,
          steps: snapshot.steps,
          missingRequired: snapshot.missingRequired,
          advisoryGaps: List.unmodifiable(advisories),
        );
      });
    } catch (_) {
      // Pricing advisories are intentionally non-blocking and must never fail review.
      return snapshot;
    }
  }

  Future<void> change(ProductLifecycleAction action) async {
    if (_processing || state is! ProductReviewLoaded) return;
    final snapshot = (state as ProductReviewLoaded).snapshot;
    _processing = true;
    emit(ProductReviewProcessing(snapshot, action));
    try {
      final result = await _changeStatus(productId: _productId, expectedStatus: snapshot.status, action: action);
      if (isClosed) return;
      await result.fold<Future<void>>(
        (failure) async {
          if (failure.messageKey == ErpErrorKeys.requiredAttributesMissing) {
            final refreshed = await _getReview(_productId);
            if (isClosed) return;
            await refreshed.fold<Future<void>>(
              (_) async => emit(ProductReviewError(failure)),
              (next) async => emit(ProductReviewLoaded(await _withPricingAdvisories(next), notice: failure)),
            );
            return;
          }
          emit(ProductReviewError(failure));
        },
        (next) async => emit(ProductReviewLoaded(await _withPricingAdvisories(next))),
      );
    } finally {
      _processing = false;
    }
  }
}
