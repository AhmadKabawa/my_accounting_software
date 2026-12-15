import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';

abstract interface class PricingRulesRemoteDataSource {
  Future<ApiResult<List<PricingRule>>> list();
  Future<ApiResult<PricingRule>> get(int id);
  Future<ApiResult<PricingRule>> save(PricingRuleDraft draft);
  Future<ApiResult<PricingRule>> setStatus(int id, String status);
  Future<ApiResult<Map<String, dynamic>>> delete(int id);
}
