import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_model.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_market_cost.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_market_cost_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_market_cost_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';

class ProductPricingRepositoryImpl
    with RepositoryExecutor
    implements ProductPricingRepository, ProductMarketCostRepository {
  const ProductPricingRepositoryImpl(
    this._remote, {
    ProductMarketCostRemoteDataSource? marketCostRemote,
  }) : _marketCostRemote = marketCostRemote;

  final ProductPricingRemoteDataSource _remote;
  final ProductMarketCostRemoteDataSource? _marketCostRemote;

  @override
  Future<List<String>> getReviewAdvisoryGaps(
    int productId, {
    required bool includeCosts,
  }) async {
    try {
      final listsResult = await getActivePriceLists();
      final lists = listsResult.fold(
        (_) => <ProductPricingPriceList>[],
        (items) => items,
      );
      if (lists.isEmpty) return const [];
      final list = lists.firstWhere(
        (item) => item.isDefault,
        orElse: () => lists.first,
      );
      final rowsResult = await getProductPricing(productId, list.id);
      return rowsResult.fold((_) => const <String>[], (rows) {
        final advisories = <String>[];
        if (rows.any((row) => row.effectivePrice == null))
          advisories.add('variants_without_price');
        if (includeCosts &&
            rows.any(
              (row) => row.averageCost == null && row.lastPurchaseCost == null,
            )) {
          advisories.add('variants_without_cost');
        }
        return List.unmodifiable(advisories);
      });
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<Either<Failure, String>> getProductName(int productId) =>
      execute(() async {
        final result = await _remote.getProductName(productId);
        return result.toEither().map((rows) {
          if (rows.isEmpty) throw StateError('Product name was not returned');
          final name = rows.first.name.trim();
          if (name.isEmpty) throw StateError('Product name is empty');
          return name;
        });
      });

  @override
  Future<Either<Failure, List<ProductPricingPriceList>>>
  getActivePriceLists() => execute(() async {
    final result = await _remote.getActivePriceLists();
    return result.toEither().map(
      (rows) => rows.map((row) => row.toEntity()).toList(),
    );
  });

  @override
  Future<Either<Failure, List<ProductPricingCurrency>>> getCurrencies() =>
      execute(() async {
        final result = await _remote.getCurrencies();
        return result.toEither().map(
          (rows) => rows.map((row) => row.toEntity()).toList(),
        );
      });

  @override
  Future<Either<Failure, List<ProductPricingExchangeRate>>>
  getLatestApprovedExchangeRates() => execute(() async {
    final result = await _remote.getLatestApprovedExchangeRates();
    return result.toEither().map(
      (rows) => rows.map((row) => row.toEntity()).toList(),
    );
  });

  @override
  Future<Either<Failure, List<ProductVariantPricing>>> getProductPricing(
    int productId,
    int priceListId,
  ) => execute(() async {
    final result = await _remote.getProductPricing(productId, priceListId);
    return result.toEither().map(
      (rows) => rows.map((row) => row.toEntity()).toList(),
    );
  });

  @override
  Future<Either<Failure, List<ProductPricingDetail>>> getProductPricingDetail(
    int productId,
    int priceListId,
  ) => execute(() async {
    final result = await _remote.getProductPricingDetail(
      productId,
      priceListId,
    );
    return result.toEither().map(
      (rows) => rows.map((row) => row.toEntity()).toList(),
    );
  });

  @override
  Future<Either<Failure, List<ProductRulePricing>>> getProductRulePricing(
    int productId,
    int priceListId,
  ) => execute(() async {
    final result = await _remote.getProductRulePricing(productId, priceListId);
    return result.toEither().map(
      (rows) => rows.map((row) => row.toEntity()).toList(),
    );
  });

  @override
  Future<Either<Failure, List<ProductApplicableRule>>>
  getProductApplicableRules(int productId, int priceListId) =>
      execute(() async {
        final result = await _remote.getProductApplicableRules(
          productId,
          priceListId,
        );
        return result.toEither().map(
          (rows) => rows.map((row) => row.toEntity()).toList(),
        );
      });

  @override
  Future<Either<Failure, List<ProductRuleAssignment>>>
  getProductRuleAssignments(int productId) => execute(() async {
    final result = await _remote.getProductRuleAssignments(productId);
    return result.toEither().map(
      (rows) => rows.map((row) => row.toEntity()).toList(),
    );
  });

  @override
  Future<Either<Failure, List<ProductPriceAlert>>> getProductPriceAlerts(
    int productId,
    int priceListId,
  ) => execute(() async {
    final result = await _remote.getProductPriceAlerts(productId, priceListId);
    return result.toEither().map(
      (rows) => rows.map((row) => row.toEntity()).toList(),
    );
  });

  @override
  Future<Either<Failure, ProductPriceMutationResult>> setVariantsPrice(
    List<int> ids,
    int listId,
    String amount,
    int currencyId,
  ) => _mutation(
    () => _remote.setVariantsPrice(ids, listId, amount, currencyId),
  );

  @override
  Future<Either<Failure, ProductPriceMutationResult>> clearVariantsPrice(
    List<int> ids,
    int listId,
  ) => _mutation(() => _remote.clearVariantsPrice(ids, listId));

  @override
  Future<Either<Failure, Unit>> setModelCost(
    int productId,
    String cost,
    int currencyId,
    String reason,
  ) => _ignoreResult(
    () => _remote.setModelCost(productId, cost, currencyId, reason),
  );

  @override
  Future<Either<Failure, Unit>> setVariantCost(
    int variantId,
    String cost,
    int currencyId,
    String reason,
  ) => _ignoreResult(
    () => _remote.setVariantCost(variantId, cost, currencyId, reason),
  );

  @override
  Future<Either<Failure, List<ProductMarketCost>>> getProductMarketCosts(
    int productId,
  ) {
    final remote = _marketCostRemote;
    if (remote == null) {
      return Future.value(
        Left<Failure, List<ProductMarketCost>>(const UnexpectedFailure()),
      );
    }
    return execute(() async {
      final result = await remote.getProductMarketCosts(productId);
      return result.toEither().map(
        (rows) => rows.map((row) => row.toEntity()).toList(),
      );
    });
  }

  @override
  Future<Either<Failure, List<ProductMarketCost>>> getVariantMarketCostHistory(
    int variantId,
  ) {
    final remote = _marketCostRemote;
    if (remote == null) {
      return Future.value(
        Left<Failure, List<ProductMarketCost>>(const UnexpectedFailure()),
      );
    }
    return execute(() async {
      final result = await remote.getVariantMarketCostHistory(variantId);
      return result.toEither().map(
        (rows) => rows.map((row) => row.toEntity()).toList(),
      );
    });
  }

  @override
  Future<Either<Failure, int>> setVariantsMarketCost(
    List<int> ids,
    String amount,
    int currencyId,
    String reason,
  ) {
    final remote = _marketCostRemote;
    if (remote == null) {
      return Future.value(Left<Failure, int>(const UnexpectedFailure()));
    }
    return execute(
      () async => (await remote.setVariantsMarketCost(
        ids,
        amount,
        currencyId,
        reason,
      )).toEither(),
    );
  }

  @override
  Future<Either<Failure, List<ProductCostPreview>>> previewCostChange(
    List<int> ids,
    String cost,
  ) => execute(() async {
    final result = await _remote.previewCostChange(ids, cost);
    return result.toEither().map(
      (rows) => rows.map((row) => row.toEntity()).toList(),
    );
  });

  Future<Either<Failure, Unit>> _ignoreResult<T>(
    Future<ApiResult<T>> Function() action,
  ) => execute(() async => (await action()).toEither().map((_) => unit));

  Future<Either<Failure, ProductPriceMutationResult>> _mutation(
    Future<ApiResult<ProductPriceMutationModel>> Function() action,
  ) => execute(
    () async => (await action()).toEither().map((model) => model.toEntity()),
  );
}
