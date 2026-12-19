import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/products_repository.dart';

class GetProductsUseCase {
  const GetProductsUseCase(this._repository);
  final ProductsRepository _repository;
  Future<Either<Failure, PaginatedResult<Product>>> call(
    ProductListQuery query,
  ) => _repository.getProducts(query);
}
