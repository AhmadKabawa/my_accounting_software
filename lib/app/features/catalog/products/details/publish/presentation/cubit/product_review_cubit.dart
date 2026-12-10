import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/use_cases/get_product_review_use_case.dart';

sealed class ProductReviewState extends Equatable {
  const ProductReviewState();
  @override
  List<Object?> get props => [];
}
class ProductReviewLoading extends ProductReviewState {
  const ProductReviewLoading();
}
class ProductReviewLoaded extends ProductReviewState {
  const ProductReviewLoaded(this.snapshot);
  final ProductReviewSnapshot snapshot;
  @override
  List<Object?> get props => [snapshot];
}
class ProductReviewError extends ProductReviewState {
  const ProductReviewError(this.failure);
  final Failure failure;
  @override
  List<Object?> get props => [failure];
}

class ProductReviewCubit extends Cubit<ProductReviewState> {
  ProductReviewCubit({required int productId, required GetProductReviewUseCase getReview})
      : _productId = productId, _getReview = getReview, super(const ProductReviewLoading());
  final int _productId;
  final GetProductReviewUseCase _getReview;

  Future<void> load() async {
    if (isClosed) return;
    emit(const ProductReviewLoading());
    final result = await _getReview(_productId);
    if (isClosed) return;
    result.fold(
      (failure) => emit(ProductReviewError(failure)),
      (snapshot) => emit(ProductReviewLoaded(snapshot)),
    );
  }

  Future<void> retry() => load();
}
