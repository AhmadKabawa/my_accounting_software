import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/data/models/product_header_summary_model.dart';

abstract interface class ProductHeaderSummaryRemoteDataSource {
  Future<ApiResult<List<ProductHeaderSummaryModel>>> getById(int productId);
}
