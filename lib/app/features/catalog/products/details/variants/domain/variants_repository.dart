import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'product_variant_record.dart';
import 'variant_unit_record.dart';
import 'variant_options_record.dart';

abstract interface class VariantsRepository {
  Future<Either<Failure, List<ProductVariantRecord>>> load(int productId);
  Future<Either<Failure, List<VariantUnitRecord>>> loadUnits();
  Future<Either<Failure, VariantOptionsRecord>> loadOptions(int productId);
  Future<Either<Failure, List<String>>> reserveVariantSkus(
    List<String> baseSkus,
  );
}
