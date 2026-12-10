import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';

abstract interface class ProductReviewRepository {
  Future<Either<Failure, ProductReviewSnapshot>> getReview(int productId);
}
