import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import '../domain/product_variant_record.dart';
import '../domain/variant_unit_record.dart';
import '../domain/variant_options_record.dart';

abstract interface class VariantsRemoteDataSource {
  Future<ApiResult<List<ProductVariantRecord>>> load(int productId);
  Future<ApiResult<List<VariantUnitRecord>>> loadUnits();
  Future<ApiResult<VariantOptionsRecord>> loadOptions(int productId);
  Future<ApiResult<List<String>>> reserveVariantSkus(List<String> baseSkus);
}
