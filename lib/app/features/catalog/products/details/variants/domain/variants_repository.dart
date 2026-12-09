import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'product_variant_record.dart';

abstract interface class VariantsRepository {
  Future<Either<Failure, List<ProductVariantRecord>>> load(int productId);
}
