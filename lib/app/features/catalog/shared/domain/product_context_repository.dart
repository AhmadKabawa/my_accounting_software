import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'product_context.dart';

abstract interface class ProductContextRepository {
  Future<Either<Failure, ProductContext>> get(int productId);
  Future<Either<Failure, ProductContext>> getWithRollups(
    int productId, {
    required int? branchId,
  });
  void invalidate(int productId);
  void clear();
}
