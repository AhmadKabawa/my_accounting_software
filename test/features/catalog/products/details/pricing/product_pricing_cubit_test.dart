import 'package:accounting_software/app/core/foundation/costs/accounting_cost_operations.dart';
import 'package:accounting_software/app/core/foundation/costs/cost_change_preview.dart';
import 'package:accounting_software/app/core/foundation/costs/cost_currency.dart';
import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';

class _ProductPricingFake
    implements ProductPricingRepository, AccountingCostOperations {
  _ProductPricingFake(
    this.rows, {
    this.priceLists = const [],
    this.currencies = const [],
    this.rates = const [],
    this.rulePrices = const [],
    this.applicableRules = const [],
    this.failRulePricing = false,
    this.failApplicableRules = false,
    this.failPriceListIds = const {},
    this.failProductName = false,
    this.pricingDetails = const [],
  });
  final List<ProductVariantPricing> rows;
  final Map<int, List<ProductVariantPricing>> rowsByPriceList = {};
  final List<ProductPricingPriceList> priceLists;
  final List<ProductPricingCurrency> currencies;
  final List<ProductPricingExchangeRate> rates;
  final List<ProductRulePricing> rulePrices;
  final List<ProductApplicableRule> applicableRules;
  final List<ProductPricingDetail> pricingDetails;
  final bool failRulePricing;
  final bool failApplicableRules;
  final Set<int> failPriceListIds;
  bool failProductName;
  int rulePricingCalls = 0;
  Completer<Either<Failure, List<ProductRulePricing>>>?
  firstRulePricingCompleter;
  Completer<void>? firstRulePricingStarted;
  final List<int> requestedPriceListIds = [];
  List<int>? lastSetIds;
  List<int>? lastClearIds;
  final List<({List<int> ids, int listId, String amount, int currencyId})>
  setCalls = [];
  String? lastAmount;
  int? lastListId;
  int reloadCount = 0;
  List<int>? lastPreviewIds;
  String? lastPreviewCost;

  @override
  Future<Either<Failure, String>> getProductName(int productId) async =>
      failProductName
      ? const Left(ServerFailure())
      : const Right('Test product');
  @override
  Future<Either<Failure, List<ProductPricingPriceList>>>
  getActivePriceLists() async => Right(priceLists);
  @override
  Future<Either<Failure, List<ProductPricingCurrency>>> getCurrencies() async =>
      Right(currencies);
  @override
  Future<Either<Failure, List<ProductPricingExchangeRate>>>
  getLatestApprovedExchangeRates() async => Right(rates);
  @override
  Future<Either<Failure, List<ProductVariantPricing>>> getProductPricing(
    int productId,
    int priceListId,
  ) async {
    reloadCount++;
    lastListId = priceListId;
    requestedPriceListIds.add(priceListId);
    if (failPriceListIds.contains(priceListId))
      return const Left(ServerFailure());
    return Right(rowsByPriceList[priceListId] ?? rows);
  }

  @override
  Future<Either<Failure, List<ProductPricingDetail>>> getProductPricingDetail(
    int productId,
    int priceListId,
  ) async => Right(pricingDetails);
  @override
  Future<Either<Failure, List<ProductRulePricing>>> getProductRulePricing(
    int productId,
    int priceListId,
  ) {
    rulePricingCalls++;
    if (rulePricingCalls == 1 && firstRulePricingCompleter != null) {
      if (firstRulePricingStarted?.isCompleted == false) {
        firstRulePricingStarted!.complete();
      }
      return firstRulePricingCompleter!.future;
    }
    return Future.value(
      failRulePricing ? const Left(ServerFailure()) : Right(rulePrices),
    );
  }

  @override
  Future<Either<Failure, List<ProductApplicableRule>>>
  getProductApplicableRules(int productId, int priceListId) async =>
      failApplicableRules
      ? const Left(ServerFailure())
      : Right(applicableRules);
  @override
  Future<Either<Failure, List<ProductPriceAlert>>> getProductPriceAlerts(
    int productId,
    int priceListId,
  ) async => const Right([]);
  @override
  Future<Either<Failure, List<ProductRuleAssignment>>>
  getProductRuleAssignments(int productId) async => const Right([]);
  @override
  Future<Either<Failure, ProductPriceMutationResult>> setVariantsPrice(
    List<int> ids,
    int priceListId,
    String amount,
    int currencyId,
  ) async {
    lastSetIds = ids;
    lastListId = priceListId;
    lastAmount = amount;
    setCalls.add((
      ids: ids,
      listId: priceListId,
      amount: amount,
      currencyId: currencyId,
    ));
    return const Right(
      ProductPriceMutationResult(updatedCount: 2, deletedFutureCount: 0),
    );
  }

  @override
  Future<Either<Failure, ProductPriceMutationResult>> clearVariantsPrice(
    List<int> ids,
    int priceListId,
  ) async {
    lastClearIds = ids;
    lastListId = priceListId;
    return const Right(
      ProductPriceMutationResult(updatedCount: 2, deletedFutureCount: 1),
    );
  }

  @override
  Future<Either<Failure, List<CostChangePreview>>> previewChange({
    required List<int> variantIds,
    required String newCost,
    CostCurrency? currency,
  }) async {
    final ids = variantIds;
    final cost = newCost;
    lastPreviewIds = ids;
    lastPreviewCost = cost;
    return Right([
      CostChangePreview(
        variantId: ids.first,
        quantityOnHand: '3',
        oldAverageCost: '5',
        newAverageCost: cost,
        valuationDelta: '15',
      ),
    ]);
  }

  @override
  Future<Either<Failure, Unit>> setModelCost({
    required int productId,
    required String cost,
    required int currencyId,
    required String reason,
  }) async => const Right(unit);
  @override
  Future<Either<Failure, Unit>> setVariantCost({
    required int variantId,
    required String cost,
    required int currencyId,
    required String reason,
  }) async => const Right(unit);
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ProductPricingPriceList _list(
  int id, {
  bool isDefault = false,
  int currencyId = 1,
  String currencyCode = 'USD',
}) => ProductPricingPriceList(
  id: id,
  name: 'List $id',
  currencyId: currencyId,
  currencyCode: currencyCode,
  currencyName: currencyCode,
  priceType: 'retail',
  isDefault: isDefault,
  isActive: true,
);

ProductVariantPricing _variant(
  int id, {
  String source = 'MANUAL',
  String? price = '25',
  bool future = false,
}) => ProductVariantPricing(
  variantId: id,
  sku: 'SKU$id',
  colorName: 'Black',
  sizeName: 'M',
  isActive: true,
  quantityOnHand: '0',
  hasFuturePrice: future,
  effectivePrice: price,
  priceSource: source,
);

void main() {
  group('ProductPricingCubit', () {
    test('loads the default active list and pricing rows', () async {
      final remote = _ProductPricingFake(
        [_variant(10)],
        priceLists: [_list(1), _list(2, isDefault: true)],
      );
      final cubit = ProductPricingCubit(
        productId: 7,
        productPricing: remote,
        costs: remote,
      );
      await cubit.load();
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.productName, 'Test product');
      expect(cubit.state.selectedPriceList?.id, 2);
      expect(cubit.state.variants.single.variantId, 10);
      expect(remote.lastListId, 2);
      await cubit.close();
    });

    test(
      'retries product-name loading without blocking pricing when the first request fails',
      () async {
        final remote = _ProductPricingFake(
          [_variant(10)],
          priceLists: [_list(2, isDefault: true)],
          failProductName: true,
        );
        final cubit = ProductPricingCubit(
          productId: 7,
          productPricing: remote,
          costs: remote,
        );
        await cubit.load();
        await Future<void>.delayed(Duration.zero);
        expect(cubit.state.productName, isNull);
        expect(cubit.state.productNameFailure, isA<ServerFailure>());
        expect(cubit.state.variants.single.variantId, 10);
        remote.failProductName = false;
        await cubit.retryProductName();
        expect(cubit.state.productName, 'Test product');
        expect(cubit.state.productNameFailure, isNull);
        await cubit.close();
      },
    );

    test('ignores stale pricing results after switching price lists', () async {
      final remote =
          _ProductPricingFake(
              [_variant(10)],
              priceLists: [_list(1), _list(2, isDefault: true)],
            )
            ..firstRulePricingCompleter =
                Completer<Either<Failure, List<ProductRulePricing>>>()
            ..firstRulePricingStarted = Completer<void>()
            ..rowsByPriceList.addAll({
              1: [_variant(11)],
              2: [_variant(22)],
            });
      final cubit = ProductPricingCubit(
        productId: 7,
        productPricing: remote,
        costs: remote,
      );

      final initialLoad = cubit.load();
      await remote.firstRulePricingStarted!.future;
      expect(cubit.state.selectedPriceList?.id, 2);

      await cubit.selectPriceList(_list(1));
      expect(cubit.state.selectedPriceList?.id, 1);
      expect(cubit.state.variants.single.variantId, 11);

      remote.firstRulePricingCompleter!.complete(const Right([]));
      await initialLoad;

      expect(cubit.state.selectedPriceList?.id, 1);
      expect(cubit.state.variants.single.variantId, 11);
      await cubit.close();
    });

    test(
      'loads prices for every active list and isolates one list failure',
      () async {
        final remote = _ProductPricingFake(
          [_variant(10)],
          priceLists: [_list(1), _list(2, isDefault: true), _list(3)],
          failPriceListIds: {1},
        );
        final cubit = ProductPricingCubit(
          productId: 7,
          productPricing: remote,
          costs: remote,
        );
        await cubit.load();
        expect(remote.requestedPriceListIds, [1, 2, 3]);
        expect(cubit.state.pricesByPriceList.keys, {2, 3});
        expect(cubit.state.priceListLoadFailures, {1});
        expect(cubit.state.variants.single.variantId, 10);
        await cubit.close();
      },
    );

    test(
      'keeps market cost unavailable when the optional RPC repository is absent',
      () async {
        final cubit = ProductPricingCubit(
          productId: 7,
          productPricing: _ProductPricingFake(
            [_variant(10)],
            priceLists: [_list(2, isDefault: true)],
          ),
        );
        await cubit.load();
        expect(cubit.state.marketCostAvailable, isFalse);
        expect(cubit.state.marketCosts, isEmpty);
        expect(cubit.state.failure, isNull);
        await cubit.close();
      },
    );

    test('handles a product with no active price lists', () async {
      final cubit = ProductPricingCubit(
        productId: 7,
        productPricing: _ProductPricingFake([]),
      );
      await cubit.load();
      expect(cubit.state.priceLists, isEmpty);
      expect(cubit.state.selectedPriceList, isNull);
      expect(cubit.state.variants, isEmpty);
      await cubit.close();
    });

    test(
      'loads the approved rate from the price-list currency to the base currency',
      () async {
        final remote = _ProductPricingFake(
          [_variant(10)],
          priceLists: [
            _list(2, isDefault: true, currencyId: 2, currencyCode: 'SYP'),
          ],
          currencies: const [
            ProductPricingCurrency(
              id: 1,
              label: 'US Dollar',
              code: 'USD',
              isActive: true,
              decimalPlaces: 2,
              roundingMethod: 'HALF_UP',
              roundingIncrement: '0.01',
              isBase: true,
            ),
            ProductPricingCurrency(
              id: 2,
              label: 'Syrian Pound',
              code: 'SYP',
              isActive: true,
              decimalPlaces: 0,
              roundingMethod: 'HALF_UP',
              roundingIncrement: '1',
            ),
          ],
          rates: [
            ProductPricingExchangeRate(
              fromCurrencyId: 2,
              toCurrencyId: 1,
              rate: '0.00008333',
              rateDate: DateTime.utc(2020, 1, 1),
            ),
          ],
        );
        final cubit = ProductPricingCubit(
          productId: 7,
          productPricing: remote,
          costs: remote,
        );
        await cubit.load();
        expect(cubit.state.baseCurrency?.id, 1);
        expect(cubit.state.exchangeRate, '0.00008333');
        expect(cubit.state.exchangeRateIsPriceToBase, isTrue);
        expect(cubit.state.currencyDecimalPlaces, 0);
        await cubit.close();
      },
    );

    test('loads rule price beside an existing manual price', () async {
      final manual = ProductVariantPricing(
        variantId: 10,
        sku: 'SKU10',
        isActive: true,
        quantityOnHand: '0',
        hasFuturePrice: false,
        manualPrice: '70',
        effectivePrice: '70',
        priceSource: 'MANUAL',
      );
      final rulePrice = ProductRulePricing(
        variantId: 10,
        ruleId: 4,
        ruleName: 'Markup 20',
        ruleMethod: 'markup',
        rulePercentage: '20',
        ruleCostBasis: 'average',
        baseCost: '50',
        rulePrice: '60',
        status: ProductRulePriceStatus.ok,
      );
      final remote = _ProductPricingFake(
        [manual],
        priceLists: [_list(2, isDefault: true)],
        rulePrices: [rulePrice],
      );
      final cubit = ProductPricingCubit(
        productId: 7,
        productPricing: remote,
        costs: remote,
      );
      await cubit.load();
      expect(cubit.state.variants.single.manualPrice, '70');
      expect(cubit.state.rulePrices.single.rulePrice, '60');
      expect(cubit.state.rulePricingUnavailable, isFalse);
      await cubit.close();
    });

    test('loads a rule price when there is no manual price', () async {
      final automatic = ProductVariantPricing(
        variantId: 11,
        sku: 'SKU11',
        isActive: true,
        quantityOnHand: null,
        hasFuturePrice: false,
        effectivePrice: '60',
        priceSource: 'RULE',
      );
      final rulePrice = ProductRulePricing(
        variantId: 11,
        ruleId: 5,
        ruleName: 'Margin 20',
        ruleMethod: 'margin',
        rulePercentage: '20',
        ruleCostBasis: 'average',
        baseCost: '48',
        rulePrice: '60',
        status: ProductRulePriceStatus.ok,
      );
      final cubit = ProductPricingCubit(
        productId: 7,
        productPricing: _ProductPricingFake(
          [automatic],
          priceLists: [_list(2, isDefault: true)],
          rulePrices: [rulePrice],
        ),
      );
      await cubit.load();
      expect(cubit.state.variants.single.manualPrice, isNull);
      expect(cubit.state.variants.single.priceSource, 'RULE');
      expect(cubit.state.rulePrices.single.rulePrice, '60');
      await cubit.close();
    });

    test(
      'loads applicable rule rank and winning flag with product pricing',
      () async {
        final winner = ProductApplicableRule(
          ruleId: 7,
          ruleName: 'Product markup',
          method: 'markup',
          percentage: '20',
          priority: 1,
          rank: 1,
          isWinning: true,
          scopeType: 'product',
          costBasis: 'average',
        );
        final cubit = ProductPricingCubit(
          productId: 7,
          productPricing: _ProductPricingFake(
            [_variant(10)],
            priceLists: [_list(2, isDefault: true)],
            applicableRules: [winner],
          ),
        );
        await cubit.load();
        expect(cubit.state.applicableRules.single.ruleId, 7);
        expect(cubit.state.applicableRules.single.isWinning, isTrue);
        await cubit.close();
      },
    );

    test(
      'rule RPC failures do not discard successfully loaded variant data',
      () async {
        final remote = _ProductPricingFake(
          [_variant(10)],
          priceLists: [_list(2, isDefault: true)],
          failRulePricing: true,
          failApplicableRules: true,
        );
        final cubit = ProductPricingCubit(
          productId: 7,
          productPricing: remote,
          costs: remote,
        );
        await cubit.load();
        expect(cubit.state.variants.single.variantId, 10);
        expect(cubit.state.rulePricingUnavailable, isTrue);
        expect(cubit.state.applicableRulesUnavailable, isTrue);
        expect(cubit.state.failure, isNull);
        await cubit.close();
      },
    );

    test('preserves all three rule price failure statuses', () async {
      final statuses = [
        ProductRulePriceStatus.noRule,
        ProductRulePriceStatus.noCost,
        ProductRulePriceStatus.noRate,
      ];
      final remote = _ProductPricingFake(
        [_variant(10), _variant(11), _variant(12)],
        priceLists: [_list(2, isDefault: true)],
        rulePrices: [
          for (var i = 0; i < statuses.length; i++)
            ProductRulePricing(variantId: 10 + i, status: statuses[i]),
        ],
      );
      final cubit = ProductPricingCubit(
        productId: 7,
        productPricing: remote,
        costs: remote,
      );
      await cubit.load();
      expect(
        cubit.state.rulePrices.map((row) => row.status).toList(),
        statuses,
      );
      await cubit.close();
    });

    test('toggles the no-price filter and clears hidden selections', () async {
      final cubit = ProductPricingCubit(
        productId: 7,
        productPricing: _ProductPricingFake(
          [_variant(10), _variant(11)],
          priceLists: [_list(2, isDefault: true)],
        ),
      );
      await cubit.load();
      cubit.setSelectedVariantIds({10, 11});
      cubit.toggleMissingPriceFilter();
      expect(cubit.state.showMissingPriceOnly, isTrue);
      expect(cubit.state.selectedVariantIds, isEmpty);
      cubit.toggleMissingPriceFilter();
      expect(cubit.state.showMissingPriceOnly, isFalse);
      await cubit.close();
    });

    test(
      'merges original-currency detail into the selected variant rows',
      () async {
        final remote = _ProductPricingFake(
          [_variant(10)],
          priceLists: [_list(2, isDefault: true)],
          pricingDetails: const [
            ProductPricingDetail(
              variantId: 10,
              originalAmount: '125.00',
              originalCurrencyId: 2,
              entrySource: 'manual',
              fixedNonBase: true,
            ),
          ],
        );
        final cubit = ProductPricingCubit(
          productId: 7,
          productPricing: remote,
          costs: remote,
        );
        await cubit.load();
        expect(cubit.state.variants.single.originalAmount, '125.00');
        expect(cubit.state.variants.single.originalCurrencyId, 2);
        expect(cubit.state.variants.single.entrySource, 'manual');
        expect(cubit.state.variants.single.fixedNonBase, isTrue);
        await cubit.close();
      },
    );

    test('sets the selected variants price and reloads immediately', () async {
      final remote = _ProductPricingFake(
        [_variant(10), _variant(11)],
        priceLists: [_list(2, isDefault: true)],
      );
      final cubit = ProductPricingCubit(
        productId: 7,
        productPricing: remote,
        costs: remote,
      );
      await cubit.load();
      await cubit.setPrice([10, 11], '35.50', currencyId: 2);
      expect(remote.lastSetIds, [10, 11]);
      expect(remote.lastAmount, '35.50');
      expect(remote.lastListId, 2);
      expect(remote.setCalls.single.currencyId, 2);
      expect(remote.reloadCount, 2);
      expect(cubit.state.successMessage, ProductPricingSuccess.pricesSaved);
      await cubit.close();
    });

    test(
      'manual price can target a non-selected list and reloads the selected view',
      () async {
        final remote = _ProductPricingFake(
          [_variant(10)],
          priceLists: [
            _list(2, isDefault: true),
            _list(3, currencyId: 7, currencyCode: 'EUR'),
          ],
        );
        final cubit = ProductPricingCubit(
          productId: 7,
          productPricing: remote,
          costs: remote,
        );
        await cubit.load();
        await cubit.setPrice([10], '22.00', priceListId: 3, currencyId: 7);
        expect(remote.setCalls.single.listId, 3);
        expect(remote.setCalls.single.currencyId, 7);
        expect(cubit.state.selectedPriceList?.id, 2);
        expect(remote.reloadCount, 4);
        await cubit.close();
      },
    );

    test(
      'manual price stores the explicitly selected currency, not the list currency',
      () async {
        final remote = _ProductPricingFake(
          [_variant(10)],
          priceLists: [
            _list(2, isDefault: true, currencyId: 1, currencyCode: 'USD'),
          ],
        );
        final cubit = ProductPricingCubit(
          productId: 7,
          productPricing: remote,
          costs: remote,
        );
        await cubit.load();
        await cubit.setPrice([10], '1550', currencyId: 2);
        expect(remote.setCalls.single.listId, 2);
        expect(remote.setCalls.single.currencyId, 2);
        expect(remote.setCalls.single.currencyId, isNot(1));
        await cubit.close();
      },
    );

    test(
      'returns selected variants to automatic pricing and reloads',
      () async {
        final remote = _ProductPricingFake(
          [_variant(10)],
          priceLists: [_list(2, isDefault: true)],
        );
        final cubit = ProductPricingCubit(
          productId: 7,
          productPricing: remote,
          costs: remote,
        );
        await cubit.load();
        await cubit.clearAutomatic([10]);
        expect(remote.lastClearIds, [10]);
        expect(remote.lastListId, 2);
        expect(remote.reloadCount, 2);
        expect(
          cubit.state.successMessage,
          ProductPricingSuccess.automaticRestored,
        );
        await cubit.close();
      },
    );

    test(
      'percentage change targets the requested list and reports its impact',
      () async {
        final remote =
            _ProductPricingFake(
                [_variant(10)],
                priceLists: [
                  _list(2, isDefault: true),
                  _list(3, currencyId: 7, currencyCode: 'EUR'),
                ],
              )
              ..rowsByPriceList[3] = [
                const ProductVariantPricing(
                  variantId: 10,
                  sku: 'SKU10',
                  isActive: true,
                  quantityOnHand: '0',
                  hasFuturePrice: false,
                  effectivePrice: '100',
                  effectiveCurrencyId: 7,
                  priceSource: 'MANUAL',
                ),
                const ProductVariantPricing(
                  variantId: 11,
                  sku: 'SKU11',
                  isActive: true,
                  quantityOnHand: '0',
                  hasFuturePrice: false,
                  effectivePrice: '50',
                  effectiveCurrencyId: 7,
                  priceSource: 'RULE',
                ),
              ];
        final cubit = ProductPricingCubit(
          productId: 7,
          productPricing: remote,
          costs: remote,
        );
        await cubit.load();
        await cubit.changePricesByPercentage([10, 11], 3, '10');
        expect(remote.setCalls, hasLength(2));
        expect(remote.setCalls.map((call) => call.listId), everyElement(3));
        expect(remote.setCalls.map((call) => call.amount), ['110', '55']);
        expect(remote.setCalls.map((call) => call.currencyId), everyElement(7));
        expect(cubit.state.successMessageArgs, {
          'count': '4',
          'list': 'List 3',
        });
        await cubit.close();
      },
    );

    test(
      'copy from list preserves each source price and currency in target list',
      () async {
        final remote =
            _ProductPricingFake(
                [_variant(10)],
                priceLists: [
                  _list(2, isDefault: true),
                  _list(3, currencyId: 7, currencyCode: 'EUR'),
                ],
              )
              ..rowsByPriceList[3] = [
                const ProductVariantPricing(
                  variantId: 10,
                  sku: 'SKU10',
                  isActive: true,
                  quantityOnHand: '0',
                  hasFuturePrice: false,
                  effectivePrice: '89.50',
                  effectiveCurrencyId: 7,
                  priceSource: 'MANUAL',
                ),
              ];
        final cubit = ProductPricingCubit(
          productId: 7,
          productPricing: remote,
          costs: remote,
        );
        await cubit.load();
        await cubit.copyPricesFromList(
          [10],
          sourcePriceListId: 3,
          targetPriceListId: 2,
        );
        expect(remote.setCalls.single.listId, 2);
        expect(remote.setCalls.single.amount, '89.50');
        expect(remote.setCalls.single.currencyId, 7);
        expect(cubit.state.successMessageArgs, {
          'count': '2',
          'list': 'List 2',
        });
        await cubit.close();
      },
    );

    test('restore-to-rule operation can target a non-selected list', () async {
      final remote = _ProductPricingFake(
        [_variant(10)],
        priceLists: [_list(2, isDefault: true), _list(3)],
      );
      final cubit = ProductPricingCubit(
        productId: 7,
        productPricing: remote,
        costs: remote,
      );
      await cubit.load();
      await cubit.clearAutomatic([10], priceListId: 3);
      expect(remote.lastClearIds, [10]);
      expect(remote.lastListId, 3);
      expect(cubit.state.successMessageArgs, {'count': '2', 'list': 'List 3'});
      await cubit.close();
    });

    test(
      'saves matrix prices in grouped calls rather than per variant',
      () async {
        final remote = _ProductPricingFake(
          [_variant(10), _variant(11), _variant(12), _variant(13)],
          priceLists: [_list(2, isDefault: true)],
        );
        final cubit = ProductPricingCubit(
          productId: 7,
          productPricing: remote,
          costs: remote,
        );
        await cubit.load();
        await cubit.saveMatrixPrices(
          {
            '10': [10, 11],
            '20': [12],
          },
          [13],
          currencyId: 1,
        );
        expect(remote.setCalls, hasLength(2));
        expect(remote.setCalls[0].ids, [10, 11]);
        expect(remote.setCalls[0].listId, 2);
        expect(remote.setCalls[0].amount, '10');
        expect(remote.setCalls[0].currencyId, 1);
        expect(remote.setCalls[1].ids, [12]);
        expect(remote.setCalls[1].listId, 2);
        expect(remote.setCalls[1].amount, '20');
        expect(remote.setCalls[1].currencyId, 1);
        expect(remote.lastClearIds, [13]);
        expect(cubit.state.successMessage, ProductPricingSuccess.pricesSaved);
        await cubit.close();
      },
    );

    test(
      'previews cost changes before mutation with selected variant ids',
      () async {
        final remote = _ProductPricingFake(
          [_variant(10)],
          priceLists: [_list(2, isDefault: true)],
        );
        final cubit = ProductPricingCubit(
          productId: 7,
          productPricing: remote,
          costs: remote,
        );
        await cubit.load();
        final preview = await cubit.previewCostChange([10], '12.50');
        expect(remote.lastPreviewIds, [10]);
        expect(remote.lastPreviewCost, '12.50');
        expect(preview?.single.quantityOnHand, '3');
        expect(preview?.single.valuationDelta, '15');
        await cubit.close();
      },
    );

    test(
      'keeps NO_RATE as a distinct source instead of treating it as no price',
      () async {
        final cubit = ProductPricingCubit(
          productId: 7,
          productPricing: _ProductPricingFake(
            [_variant(10, source: 'NO_RATE', price: null)],
            priceLists: [_list(2, isDefault: true)],
          ),
        );
        await cubit.load();
        expect(cubit.state.variants.single.priceSource, 'NO_RATE');
        expect(cubit.state.variants.single.effectivePrice, isNull);
        await cubit.close();
      },
    );
  });
}
