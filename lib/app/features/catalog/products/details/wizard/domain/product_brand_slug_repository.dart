import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';

abstract interface class ProductBrandSlugRepository {
  Future<Either<Failure, String?>> getSlug(int brandId);
}
