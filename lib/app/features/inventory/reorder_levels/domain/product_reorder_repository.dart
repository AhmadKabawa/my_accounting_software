import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'product_reorder_policy.dart';

abstract interface class ProductReorderRepository {
  Future<Either<Failure, ProductReorderPolicy>> load(
    int productId, {
    int? warehouseId,
  });

  Future<Either<Failure, ProductReorderReceipt>> save(
    ProductReorderUpdate update,
  );
}
