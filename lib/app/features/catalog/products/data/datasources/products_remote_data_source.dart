import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/catalog/products/data/models/product_model.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';

abstract interface class ProductsRemoteDataSource {
  Future<ApiResult<PaginatedResult<ProductModel>>> getProducts(
    ProductListQuery query,
  );
}
