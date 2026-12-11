import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/data/datasources/product_descriptive_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/domain/entities/product_descriptive_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/domain/repositories/product_descriptive_repository.dart';

class ProductDescriptiveRepositoryImpl
    with RepositoryExecutor
    implements ProductDescriptiveRepository {
  const ProductDescriptiveRepositoryImpl(this._remote);

  final ProductDescriptiveRemoteDataSource _remote;

  @override
  Future<Either<Failure, ProductDescriptiveData>> load(int productId) =>
      execute(
        () async => (await _remote.load(productId)).toEither(),
      );
}
