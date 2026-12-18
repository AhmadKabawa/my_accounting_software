import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_lifecycle_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/repositories/product_review_repository.dart';

class ChangeProductStatusUseCase {
  const ChangeProductStatusUseCase(this._repository);
  final ProductReviewRepository _repository;
  Future<Either<Failure, ProductReviewSnapshot>> call({
    required int productId,
    required String expectedStatus,
    required ProductLifecycleAction action,
  }) => _repository.changeStatus(
    productId: productId,
    expectedStatus: expectedStatus,
    action: action,
  );
}
