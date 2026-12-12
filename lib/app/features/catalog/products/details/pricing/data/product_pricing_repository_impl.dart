import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_model.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';

class ProductPricingRepositoryImpl
    with RepositoryExecutor
    implements ProductPricingRepository {
  const ProductPricingRepositoryImpl(this._remote);

  final ProductPricingRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<ProductPricingPriceList>>> getActivePriceLists() =>
      execute(() async {
        final result = await _remote.getActivePriceLists();
        return result.toEither().map((rows) => rows.map((row) => row.toEntity()).toList());
      });

  @override
  Future<Either<Failure, List<ProductPricingCurrency>>> getCurrencies() =>
      execute(() async {
        final result = await _remote.getCurrencies();
        return result.toEither().map((rows) => rows.map((row) => row.toEntity()).toList());
      });

  @override
  Future<Either<Failure, List<ProductPricingExchangeRate>>> getLatestApprovedExchangeRates() =>
      execute(() async {
        final result = await _remote.getLatestApprovedExchangeRates();
        return result.toEither().map((rows) => rows.map((row) => row.toEntity()).toList());
      });

  @override
  Future<Either<Failure, List<ProductVariantPricing>>> getProductPricing(
    int productId,
    int priceListId,
  ) => execute(() async {
    final result = await _remote.getProductPricing(productId, priceListId);
    return result.toEither().map(
      (models) => models.map((model) => model.toEntity()).toList(),
    );
  });

  @override
  Future<Either<Failure, ProductPriceMutationResult>> setVariantsPrice(
    List<int> ids,
    int listId,
    String amount,
  ) => _mutation(() => _remote.setVariantsPrice(ids, listId, amount));

  @override
  Future<Either<Failure, ProductPriceMutationResult>> clearVariantsPrice(
    List<int> ids,
    int listId,
  ) => _mutation(() => _remote.clearVariantsPrice(ids, listId));

  @override
  Future<Either<Failure, Unit>> setModelCost(int productId, String cost, int currencyId, String reason) =>
      _ignoreResult(() => _remote.setModelCost(productId, cost, currencyId, reason));

  @override
  Future<Either<Failure, Unit>> setVariantCost(int variantId, String cost, int currencyId, String reason) =>
      _ignoreResult(() => _remote.setVariantCost(variantId, cost, currencyId, reason));

  Future<Either<Failure, Unit>> _ignoreResult<T>(Future<ApiResult<T>> Function() action) =>
      execute(() async => (await action()).toEither().map((_) => unit));

  @override
  Future<Either<Failure, List<ProductCostPreview>>> previewCostChange(
    List<int> ids,
    String cost,
  ) => execute(() async {
    final result = await _remote.previewCostChange(ids, cost);
    return result.toEither().map(
      (models) => models.map((model) => model.toEntity()).toList(),
    );
  });

  Future<Either<Failure, ProductPriceMutationResult>> _mutation(
    Future<ApiResult<ProductPriceMutationModel>> Function() action,
  ) => execute(() async {
    final result = await action();
    return result.toEither().map((model) => model.toEntity());
  });
}
