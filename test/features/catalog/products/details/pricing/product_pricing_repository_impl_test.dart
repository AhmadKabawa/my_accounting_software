import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_model.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_product_name_model.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_lookup_model.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_repository_impl.dart';

class _FailingProductPricingRemoteDataSource
    implements ProductPricingRemoteDataSource {
  _FailingProductPricingRemoteDataSource(this.exception);

  final ApiException exception;

  @override
  Future<ApiResult<List<ProductPricingProductNameModel>>> getProductName(
    int productId,
  ) async => ApiFailure(exception);

  @override
  Future<ApiResult<List<ProductVariantPricingModel>>> getProductPricing(
    int productId,
    int priceListId,
  ) async => ApiFailure(exception);

  @override
  Future<ApiResult<List<ProductPricingDetailModel>>> getProductPricingDetail(
    int productId,
    int priceListId,
  ) async => ApiFailure(exception);

  @override
  Future<ApiResult<List<ProductRulePricingModel>>> getProductRulePricing(
    int productId,
    int priceListId,
  ) async => ApiFailure(exception);

  @override
  Future<ApiResult<List<ProductApplicableRuleModel>>> getProductApplicableRules(
    int productId,
    int priceListId,
  ) async => ApiFailure(exception);

  @override
  Future<ApiResult<List<ProductRuleAssignmentModel>>> getProductRuleAssignments(
    int productId,
  ) async => ApiFailure(exception);

  @override
  Future<ApiResult<List<ProductPriceAlertModel>>> getProductPriceAlerts(
    int productId,
    int priceListId,
  ) async => ApiFailure(exception);

  @override
  Future<ApiResult<ProductPriceMutationModel>> setVariantsPrice(
    List<int> ids,
    int priceListId,
    String amount,
    int currencyId,
  ) async => ApiFailure(exception);

  @override
  Future<ApiResult<ProductPriceMutationModel>> clearVariantsPrice(
    List<int> ids,
    int priceListId,
  ) async => ApiFailure(exception);

  @override
  Future<ApiResult<int>> setModelCost(
    int productId,
    String cost,
    int currencyId,
    String reason,
  ) async => ApiFailure(exception);

  @override
  Future<ApiResult<num>> setVariantCost(
    int variantId,
    String cost,
    int currencyId,
    String reason,
  ) async => ApiFailure(exception);

  @override
  Future<ApiResult<List<ProductPricingPriceListModel>>>
  getActivePriceLists() async => ApiFailure(exception);

  @override
  Future<ApiResult<List<ProductPricingCurrencyModel>>> getCurrencies() async =>
      ApiFailure(exception);

  @override
  Future<ApiResult<List<ProductPricingExchangeRateModel>>>
  getLatestApprovedExchangeRates() async => ApiFailure(exception);

  @override
  Future<ApiResult<List<ProductCostPreviewModel>>> previewCostChange(
    List<int> ids,
    String newCost,
  ) async => ApiFailure(exception);
}

void main() {
  group('ProductPricingRepositoryImpl failure mapping', () {
    test(
      'keeps the optional market-cost API unavailable for legacy remote sources',
      () async {
        final repository = ProductPricingRepositoryImpl(
          _FailingProductPricingRemoteDataSource(
            ApiException.erp(errorCode: 'ERP16'),
          ),
        );
        final result = await repository.getProductMarketCosts(1);
        result.fold(
          (failure) => expect(failure, isA<UnexpectedFailure>()),
          (_) => fail('Expected optional API to be unavailable'),
        );
      },
    );

    test('maps ERP16 to PermissionFailure for every operation', () async {
      final repository = ProductPricingRepositoryImpl(
        _FailingProductPricingRemoteDataSource(
          ApiException.erp(errorCode: 'ERP16'),
        ),
      );

      final failures = await Future.wait([
        repository
            .getProductPricing(1, 1)
            .then((result) => result.fold((failure) => failure, (_) => null)),
        repository
            .getProductRulePricing(1, 1)
            .then((result) => result.fold((failure) => failure, (_) => null)),
        repository
            .getProductApplicableRules(1, 1)
            .then((result) => result.fold((failure) => failure, (_) => null)),
        repository
            .getProductRuleAssignments(1)
            .then((result) => result.fold((failure) => failure, (_) => null)),
        repository
            .getProductPriceAlerts(1, 1)
            .then((result) => result.fold((failure) => failure, (_) => null)),
        repository
            .setVariantsPrice([1], 1, '10', 1)
            .then((result) => result.fold((failure) => failure, (_) => null)),
        repository
            .clearVariantsPrice([1], 1)
            .then((result) => result.fold((failure) => failure, (_) => null)),
        repository
            .previewCostChange([1], '10')
            .then((result) => result.fold((failure) => failure, (_) => null)),
        repository
            .setModelCost(1, '10', 1, 'manual')
            .then((result) => result.fold((failure) => failure, (_) => null)),
        repository
            .setVariantCost(1, '10', 1, 'manual')
            .then((result) => result.fold((failure) => failure, (_) => null)),
      ]);

      for (final failure in failures) {
        expect(failure, isA<PermissionFailure>());
      }
    });

    test(
      'maps ERP22 to ValidationFailure without exposing server text',
      () async {
        final repository = ProductPricingRepositoryImpl(
          _FailingProductPricingRemoteDataSource(
            ApiException.erp(
              errorCode: 'ERP22',
              serverMessage: 'private database detail',
            ),
          ),
        );

        final result = await repository.setVariantsPrice([1], 1, '0', 1);

        result.fold((failure) {
          expect(failure, isA<ValidationFailure>());
          expect(failure, isNot(isA<PermissionFailure>()));
          expect(failure.messageKey.key, isNot('private database detail'));
        }, (_) => fail('Expected a validation failure'));
      },
    );
  });
}
