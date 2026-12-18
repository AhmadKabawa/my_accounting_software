import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_lifecycle_action.dart';

abstract interface class ProductReviewRepository {
  Future<Either<Failure, ProductReviewSnapshot>> getReview(int productId);
  Future<Either<Failure, ProductReviewSnapshot>> changeStatus({
    required int productId,
    required String expectedStatus,
    required ProductLifecycleAction action,
  });
}
