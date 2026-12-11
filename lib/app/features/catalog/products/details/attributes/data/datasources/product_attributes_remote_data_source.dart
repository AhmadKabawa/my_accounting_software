import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/domain/entities/product_attributes_data.dart';

abstract interface class ProductAttributesRemoteDataSource {
  Future<ApiResult<ProductAttributesData>> load({
    required int productId,
    required int productTypeId,
  });

  Future<ApiResult<int>> countValuesRemovedByTypeChange({
    required int productId,
    required int nextProductTypeId,
    required Set<int> currentAttributeIds,
    required Set<int> currentOptionSetIds,
  });
}
