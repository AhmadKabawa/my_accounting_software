import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_endpoints.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_model.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_product_name_model.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_lookup_model.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_market_cost_model.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_market_cost_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_market_cost_endpoints.dart';

class ProductPricingRemoteDataSourceImpl
    implements
        ProductPricingRemoteDataSource,
        ProductMarketCostRemoteDataSource {
  const ProductPricingRemoteDataSourceImpl(this._api);
  final IApiClient _api;

  @override
  Future<ApiResult<List<ProductVariantPricingModel>>> getProductPricing(
    int productId,
    int priceListId,
  ) => _api.post(
    ProductPricingEndpoints.getProductPricing,
    data: {'p_product_id': productId, 'p_price_list_id': priceListId},
    fromJsonList: (rows) => rows
        .map(
          (row) =>
              ProductVariantPricingModel(Map<String, dynamic>.from(row as Map)),
        )
        .toList(),
  );

  @override
  Future<ApiResult<List<ProductPricingDetailModel>>> getProductPricingDetail(
    int productId,
    int priceListId,
  ) => _api.post(
    ProductPricingEndpoints.getProductPricingDetail,
    data: {'p_product_id': productId, 'p_price_list_id': priceListId},
    fromJsonList: (rows) => rows
        .map(
          (row) =>
              ProductPricingDetailModel(Map<String, dynamic>.from(row as Map)),
        )
        .toList(),
  );

  @override
  Future<ApiResult<List<ProductRulePricingModel>>> getProductRulePricing(
    int productId,
    int priceListId,
  ) => _api.post(
    ProductPricingEndpoints.getProductRulePricing,
    data: {'p_product_id': productId, 'p_price_list_id': priceListId},
    fromJsonList: (rows) => rows
        .map(
          (row) =>
              ProductRulePricingModel(Map<String, dynamic>.from(row as Map)),
        )
        .toList(),
  );

  @override
  Future<ApiResult<List<ProductApplicableRuleModel>>> getProductApplicableRules(
    int productId,
    int priceListId,
  ) => _api.post(
    ProductPricingEndpoints.getProductApplicableRules,
    data: {'p_product_id': productId, 'p_price_list_id': priceListId},
    fromJsonList: (rows) => rows
        .map(
          (row) =>
              ProductApplicableRuleModel(Map<String, dynamic>.from(row as Map)),
        )
        .toList(),
  );

  @override
  Future<ApiResult<List<ProductRuleAssignmentModel>>> getProductRuleAssignments(
    int productId,
  ) => _api.post(
    ProductPricingEndpoints.getProductRuleAssignments,
    data: {'p_product_id': productId},
    fromJsonList: (rows) => rows
        .map(
          (row) =>
              ProductRuleAssignmentModel(Map<String, dynamic>.from(row as Map)),
        )
        .toList(),
  );

  @override
  Future<ApiResult<List<ProductPriceAlertModel>>> getProductPriceAlerts(
    int productId,
    int priceListId,
  ) => _api.post(
    ProductPricingEndpoints.getProductPriceAlerts,
    data: {'p_product_id': productId, 'p_price_list_id': priceListId},
    fromJsonList: (rows) => rows
        .map(
          (row) =>
              ProductPriceAlertModel(Map<String, dynamic>.from(row as Map)),
        )
        .toList(),
  );

  @override
  Future<ApiResult<ProductPriceMutationModel>> setVariantsPrice(
    List<int> ids,
    int priceListId,
    String amount,
    int currencyId,
  ) => _api.post(
    ProductPricingEndpoints.setVariantsPrice,
    data: {
      'p_variant_ids': ids,
      'p_price_list_id': priceListId,
      'p_amount': amount,
      'p_currency_id': currencyId,
      'p_reason': null,
      'p_price_source': 'manual',
    },
    fromJsonList: (rows) =>
        ProductPriceMutationModel(Map<String, dynamic>.from(rows.first as Map)),
  );

  @override
  Future<ApiResult<ProductPriceMutationModel>> clearVariantsPrice(
    List<int> ids,
    int priceListId,
  ) => _api.post(
    ProductPricingEndpoints.clearVariantsPrice,
    data: {'p_variant_ids': ids, 'p_price_list_id': priceListId},
    fromJsonList: (rows) =>
        ProductPriceMutationModel(Map<String, dynamic>.from(rows.first as Map)),
  );

  @override
  Future<ApiResult<int>> setModelCost(
    int productId,
    String cost,
    int currencyId,
    String reason,
  ) => _api.post(
    ProductPricingEndpoints.setModelCost,
    data: {
      'p_product': productId,
      'p_cost': cost,
      'p_currency': currencyId,
      'p_reason': reason,
    },
  );

  @override
  Future<ApiResult<num>> setVariantCost(
    int variantId,
    String cost,
    int currencyId,
    String reason,
  ) => _api.post(
    ProductPricingEndpoints.setVariantCost,
    data: {
      'p_variant': variantId,
      'p_cost': cost,
      'p_currency': currencyId,
      'p_reason': reason,
    },
  );

  @override
  Future<ApiResult<List<ProductMarketCostModel>>> getProductMarketCosts(
    int productId,
  ) => _api.post(
    ProductMarketCostEndpoints.getProductMarketCosts,
    data: {'p_product_id': productId},
    fromJsonList: (rows) => rows
        .map(
          (row) =>
              ProductMarketCostModel(Map<String, dynamic>.from(row as Map)),
        )
        .toList(),
  );

  @override
  Future<ApiResult<List<ProductMarketCostModel>>> getVariantMarketCostHistory(
    int variantId,
  ) => _api.post(
    ProductMarketCostEndpoints.getVariantMarketCostHistory,
    data: {'p_variant_id': variantId},
    fromJsonList: (rows) => rows
        .map(
          (row) => ProductMarketCostModel({
            ...Map<String, dynamic>.from(row as Map),
            'variant_id': variantId,
          }),
        )
        .toList(),
  );

  @override
  Future<ApiResult<int>> setVariantsMarketCost(
    List<int> variantIds,
    String amount,
    int currencyId,
    String reason,
  ) => _api.post(
    ProductMarketCostEndpoints.setVariantsMarketCost,
    data: {
      'p_variant_ids': variantIds,
      'p_amount': amount,
      'p_currency': currencyId,
      'p_reason': reason,
    },
    fromJsonList: (rows) => int.parse(
      (Map<String, dynamic>.from(rows.first as Map)['inserted_count'] ?? 0)
          .toString(),
    ),
  );

  @override
  Future<ApiResult<List<ProductPricingProductNameModel>>> getProductName(
    int productId,
  ) => _api.get(
    ProductPricingEndpoints.products,
    queryParameters: {'select': 'name', 'id': 'eq.$productId', 'limit': '1'},
    fromJsonList: (rows) => rows
        .map(
          (row) => ProductPricingProductNameModel.fromJson(
            Map<String, Object?>.from(row as Map),
          ),
        )
        .toList(),
  );

  @override
  Future<ApiResult<List<ProductPricingPriceListModel>>>
  getActivePriceLists() => _api.get(
    ProductPricingEndpoints.priceLists,
    queryParameters: {
      'select':
          'id,name,currency_id,price_type,is_default,is_active,currencies(id,code,name)',
      'is_active': 'eq.true',
      'merged_into_id': 'is.null',
      'order': 'is_default.desc,name.asc',
      'limit': '100',
    },
    fromJsonList: (rows) => rows
        .map(
          (row) => ProductPricingPriceListModel(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList(),
  );

  @override
  Future<ApiResult<List<ProductPricingCurrencyModel>>>
  getCurrencies() => _api.get(
    ProductPricingEndpoints.currencies,
    queryParameters: {
      'select':
          'id,name,code,symbol,is_active,decimal_places,rounding_increment,rounding_method,is_base',
      'is_active': 'eq.true',
      'order': 'code.asc',
      'limit': '100',
    },
    fromJsonList: (rows) => rows
        .map(
          (row) => ProductPricingCurrencyModel(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList(),
  );

  @override
  Future<ApiResult<List<ProductPricingExchangeRateModel>>>
  getLatestApprovedExchangeRates() => _api.get(
    ProductPricingEndpoints.exchangeRates,
    queryParameters: {
      'select': 'from_currency_id,to_currency_id,rate:rate::text,rate_date',
      'is_approved': 'eq.true',
      'order': 'rate_date.desc,id.desc',
      'limit': '100',
    },
    fromJsonList: (rows) => rows
        .map(
          (row) => ProductPricingExchangeRateModel(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList(),
  );

  @override
  Future<ApiResult<List<ProductCostPreviewModel>>> previewCostChange(
    List<int> ids,
    String newCost,
  ) => _api.post(
    ProductPricingEndpoints.previewCostChange,
    data: {'p_variant_ids': ids, 'p_new_cost': newCost},
    fromJsonList: (rows) => rows
        .map(
          (row) =>
              ProductCostPreviewModel(Map<String, dynamic>.from(row as Map)),
        )
        .toList(),
  );
}
