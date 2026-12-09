import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import '../domain/product_variant_record.dart';

abstract interface class VariantsRemoteDataSource {
  Future<ApiResult<List<ProductVariantRecord>>> load(int productId);
}
