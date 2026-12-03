import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/product_brand_slug_repository.dart';

class GetProductBrandSlugUseCase {
  const GetProductBrandSlugUseCase(this._repository);
  final ProductBrandSlugRepository _repository;

  Future<Either<Failure, String?>> call(int brandId) =>
      _repository.getSlug(brandId);
}
