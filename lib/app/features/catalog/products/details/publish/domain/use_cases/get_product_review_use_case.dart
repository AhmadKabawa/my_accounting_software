import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/repositories/product_review_repository.dart';

class GetProductReviewUseCase {
  const GetProductReviewUseCase(this._repository);
  final ProductReviewRepository _repository;
  Future<Either<Failure, ProductReviewSnapshot>> call(int productId) =>
      _repository.getReview(productId);
}
