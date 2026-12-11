import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/domain/entities/product_descriptive_data.dart';

abstract interface class ProductDescriptiveRemoteDataSource {
  Future<ApiResult<ProductDescriptiveData>> load(int productId);
}
