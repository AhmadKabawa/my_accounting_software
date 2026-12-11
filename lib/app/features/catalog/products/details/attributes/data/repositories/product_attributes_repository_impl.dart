import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/data/datasources/product_attributes_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/domain/entities/product_attributes_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/domain/repositories/product_attributes_repository.dart';

class ProductAttributesRepositoryImpl
    with RepositoryExecutor
    implements ProductAttributesRepository {
  const ProductAttributesRepositoryImpl(this._remote);

  final ProductAttributesRemoteDataSource _remote;

  @override
  Future<Either<Failure, ProductAttributesData>> load({
    required int productId,
    required int productTypeId,
  }) => execute(
    () async => (await _remote.load(
      productId: productId,
      productTypeId: productTypeId,
    )).toEither(),
  );

  @override
  Future<Either<Failure, int>> countValuesRemovedByTypeChange({
    required int productId,
    required int nextProductTypeId,
    required Set<int> currentAttributeIds,
    required Set<int> currentOptionSetIds,
  }) => execute(
    () async => (await _remote.countValuesRemovedByTypeChange(
      productId: productId,
      nextProductTypeId: nextProductTypeId,
      currentAttributeIds: currentAttributeIds,
      currentOptionSetIds: currentOptionSetIds,
    )).toEither(),
  );
}
