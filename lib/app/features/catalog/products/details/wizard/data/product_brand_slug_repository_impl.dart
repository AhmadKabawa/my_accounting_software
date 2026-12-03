import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/data/product_brand_slug_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/product_brand_slug_repository.dart';

class ProductBrandSlugRepositoryImpl
    with RepositoryExecutor
    implements ProductBrandSlugRepository {
  const ProductBrandSlugRepositoryImpl(this._remote);
  final ProductBrandSlugRemoteDataSource _remote;

  @override
  Future<Either<Failure, String?>> getSlug(int brandId) =>
      execute(() async {
        final result = await _remote.getSlug(brandId);
        return switch (result) {
          ApiSuccess<List<String>>(:final data) =>
            Right<Failure, String?>(data.isEmpty ? null : data.first),
          ApiFailure<List<String>>(:final exception) =>
            Left<Failure, String?>(ExceptionMapper.map(exception)),
        };
      });
}
