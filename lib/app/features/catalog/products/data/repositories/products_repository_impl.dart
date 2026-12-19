import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/products_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/data/models/product_model.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/products_repository.dart';

class ProductsRepositoryImpl
    with RepositoryExecutor
    implements ProductsRepository {
  const ProductsRepositoryImpl(this._remote);
  final ProductsRemoteDataSource _remote;
  @override
  Future<Either<Failure, PaginatedResult<Product>>> getProducts(
    ProductListQuery query,
  ) => execute(() async {
    final result = await _remote.getProducts(query);
    return switch (result) {
      ApiSuccess<PaginatedResult<ProductModel>>(:final data) => Right(
        PaginatedResult<Product>(
          items: data.items.map((item) => item.toEntity()).toList(),
          totalCount: data.totalCount,
          currentPage: data.currentPage,
          totalPages: data.totalPages,
          isFromCache: data.isFromCache,
        ),
      ),
      ApiFailure<PaginatedResult<ProductModel>>(:final exception) => Left(
        ExceptionMapper.map(exception),
      ),
    };
  });
}
