import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import '../datasources/product_color_remote_data_source.dart';
import '../../domain/entities/product_color.dart';
import '../../domain/repositories/product_color_repository.dart';

class ProductColorRepositoryImpl
    with RepositoryExecutor
    implements ProductColorRepository {
  const ProductColorRepositoryImpl(this._remote);
  final ProductColorRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<ProductColor>>> getProductColors(int productId) =>
      execute(
        () async => (await _remote.getProductColors(productId)).toEither(),
      );

  @override
  Future<Either<Failure, List<ProductColorReference>>>
  getActiveReferenceColors() => execute(
    () async => (await _remote.getActiveReferenceColors()).toEither(),
  );

  @override
  Future<Either<Failure, Set<int>>> getColorIdsUsedByVariants(int productId) =>
      execute(
        () async =>
            (await _remote.getColorIdsUsedByVariants(productId)).toEither(),
      );
}
