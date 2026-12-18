import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_model.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_product_name_model.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_lookup_model.dart';

abstract interface class ProductPricingRemoteDataSource {
  Future<ApiResult<List<ProductPricingProductNameModel>>> getProductName(
    int productId,
  );
  Future<ApiResult<List<ProductVariantPricingModel>>> getProductPricing(
    int productId,
    int priceListId,
  );
  Future<ApiResult<List<ProductPricingDetailModel>>> getProductPricingDetail(
    int productId,
    int priceListId,
  );
  Future<ApiResult<List<ProductRulePricingModel>>> getProductRulePricing(
    int productId,
    int priceListId,
  );
  Future<ApiResult<List<ProductApplicableRuleModel>>> getProductApplicableRules(
    int productId,
    int priceListId,
  );
  Future<ApiResult<List<ProductPriceAlertModel>>> getProductPriceAlerts(
    int productId,
    int priceListId,
  );
  Future<ApiResult<List<ProductRuleAssignmentModel>>> getProductRuleAssignments(
    int productId,
  );
  Future<ApiResult<ProductPriceMutationModel>> setVariantsPrice(
    List<int> ids,
    int priceListId,
    String amount,
    int currencyId,
  );
  Future<ApiResult<ProductPriceMutationModel>> clearVariantsPrice(
    List<int> ids,
    int priceListId,
  );
  Future<ApiResult<List<ProductCostPreviewModel>>> previewCostChange(
    List<int> ids,
    String newCost,
  );
  Future<ApiResult<List<ProductPricingPriceListModel>>> getActivePriceLists();
  Future<ApiResult<List<ProductPricingCurrencyModel>>> getCurrencies();
  Future<ApiResult<List<ProductPricingExchangeRateModel>>>
  getLatestApprovedExchangeRates();
  Future<ApiResult<int>> setModelCost(
    int productId,
    String cost,
    int currencyId,
    String reason,
  );
  Future<ApiResult<num>> setVariantCost(
    int variantId,
    String cost,
    int currencyId,
    String reason,
  );
}
