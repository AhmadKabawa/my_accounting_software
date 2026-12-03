import 'package:accounting_software/app/core/foundation/types/api_result.dart';

abstract interface class ProductBrandSlugRemoteDataSource {
  Future<ApiResult<List<String>>> getSlug(int brandId);
}
