import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'product_activity.dart';

abstract interface class ProductActivityRepository {
  Future<Either<Failure, List<ProductActivity>>> load({
    required int productId,
    required Set<String> modules,
    Set<int>? variantIds,
    DateTime? from,
    DateTime? to,
    required bool capabilityAvailable,
    int? limit,
  });
}
