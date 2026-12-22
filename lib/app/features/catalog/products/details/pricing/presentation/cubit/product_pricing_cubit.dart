import 'package:dartz/dartz.dart' show Left, Unit;
import 'package:accounting_software/app/core/foundation/costs/accounting_cost_operations.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import '../../../shared/product_pricing_contracts.dart' show PrintPricingView;
import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_market_cost_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_market_cost.dart';

enum ProductPricingSuccess {
  pricesSaved,
  automaticRestored,
  costSaved,
  marketCostSaved,
}

enum ProductRuleOutcomeKind { won, overridden }

class ProductRuleOutcome extends Equatable {
  const ProductRuleOutcome(this.kind, {this.winningRuleName});
  final ProductRuleOutcomeKind kind;
  final String? winningRuleName;
  @override
  List<Object?> get props => [kind, winningRuleName];
}

class ProductPricingState extends Equatable implements PrintPricingView {
  const ProductPricingState({
    this.loading = false,
    this.saving = false,
    this.productName,
    this.productNameLoading = false,
    this.productNameFailure,
    this.priceLists = const [],
    this.selectedPriceList,
    this.variants = const [],
    this.pricesByPriceList = const {},
    this.priceListLoadFailures = const {},
    this.currenciesById = const {},
    this.showMissingPriceOnly = false,
    this.showBaseCurrencyPrices = false,
    this.rulePrices = const [],
    this.applicableRules = const [],
    this.priceAlerts = const [],
    this.ruleAssignments = const [],
    this.ruleAssignmentsUnavailable = false,
    this.priceAlertsUnavailable = false,
    this.rulePricingUnavailable = false,
    this.applicableRulesUnavailable = false,
    this.pricingDetailUnavailable = false,
    this.selectedVariantIds = const {},
    this.failure,
    this.successMessage,
    this.successMessageArgs,
    this.currencyDecimalPlaces,
    this.currencyRoundingMethod,
    this.currencyRoundingIncrement,
    this.baseCurrency,
    this.exchangeRate,
    this.exchangeRateIsPriceToBase = true,
    this.ruleOutcome,
    this.marketCosts = const [],
    this.marketCostAvailable = false,
    this.marketCostHistory = const [],
    this.marketCostHistoryVariantId,
    this.approvedExchangeRates = const [],
  });
  @override
  final bool loading;
  final bool saving;
  final String? productName;
  final bool productNameLoading;
  final Failure? productNameFailure;
  @override
  final List<ProductPricingPriceList> priceLists;
  final ProductPricingPriceList? selectedPriceList;
  @override
  final List<ProductVariantPricing> variants;
  final Map<int, List<ProductVariantPricing>> pricesByPriceList;
  final Set<int> priceListLoadFailures;
  @override
  final Map<int, ProductPricingCurrency> currenciesById;
  final bool showMissingPriceOnly;
  final bool showBaseCurrencyPrices;
  final List<ProductRulePricing> rulePrices;
  final List<ProductApplicableRule> applicableRules;
  final List<ProductPriceAlert> priceAlerts;
  final List<ProductRuleAssignment> ruleAssignments;
  final bool ruleAssignmentsUnavailable;
  final bool priceAlertsUnavailable;
  final bool rulePricingUnavailable;
  final bool applicableRulesUnavailable;
  final bool pricingDetailUnavailable;
  final Set<int> selectedVariantIds;
  @override
  final Failure? failure;
  final ProductPricingSuccess? successMessage;
  final Map<String, String>? successMessageArgs;
  final int? currencyDecimalPlaces;
  final String? currencyRoundingMethod;
  final String? currencyRoundingIncrement;
  final ProductPricingCurrency? baseCurrency;
  final String? exchangeRate;
  final bool exchangeRateIsPriceToBase;
  final ProductRuleOutcome? ruleOutcome;
  final List<ProductMarketCost> marketCosts;
  final bool marketCostAvailable;
  final List<ProductMarketCost> marketCostHistory;
  final int? marketCostHistoryVariantId;
  final List<ProductPricingExchangeRate> approvedExchangeRates;

  ProductPricingState copyWith({
    bool? loading,
    bool? saving,
    String? productName,
    bool? productNameLoading,
    Failure? productNameFailure,
    bool clearProductNameFailure = false,
    List<ProductPricingPriceList>? priceLists,
    ProductPricingPriceList? selectedPriceList,
    bool clearPriceList = false,
    List<ProductVariantPricing>? variants,
    Map<int, List<ProductVariantPricing>>? pricesByPriceList,
    Set<int>? priceListLoadFailures,
    Map<int, ProductPricingCurrency>? currenciesById,
    bool? showMissingPriceOnly,
    bool? showBaseCurrencyPrices,
    List<ProductRulePricing>? rulePrices,
    List<ProductApplicableRule>? applicableRules,
    List<ProductPriceAlert>? priceAlerts,
    List<ProductRuleAssignment>? ruleAssignments,
    bool? ruleAssignmentsUnavailable,
    bool? priceAlertsUnavailable,
    bool? rulePricingUnavailable,
    bool? applicableRulesUnavailable,
    bool? pricingDetailUnavailable,
    Set<int>? selectedVariantIds,
    Failure? failure,
    bool clearFailure = false,
    ProductPricingSuccess? successMessage,
    Map<String, String>? successMessageArgs,
    bool clearSuccess = false,
    int? currencyDecimalPlaces,
    ProductRuleOutcome? ruleOutcome,
    bool clearRuleOutcome = false,
    String? currencyRoundingMethod,
    String? currencyRoundingIncrement,
    ProductPricingCurrency? baseCurrency,
    bool clearBaseCurrency = false,
    bool clearCurrencyMetadata = false,
    String? exchangeRate,
    bool clearExchangeRate = false,
    bool? exchangeRateIsPriceToBase,
    List<ProductMarketCost>? marketCosts,
    bool? marketCostAvailable,
    List<ProductMarketCost>? marketCostHistory,
    int? marketCostHistoryVariantId,
    bool clearMarketCostHistory = false,
    List<ProductPricingExchangeRate>? approvedExchangeRates,
  }) => ProductPricingState(
    loading: loading ?? this.loading,
    saving: saving ?? this.saving,
    productName: productName ?? this.productName,
    productNameLoading: productNameLoading ?? this.productNameLoading,
    productNameFailure: clearProductNameFailure
        ? null
        : productNameFailure ?? this.productNameFailure,
    priceLists: priceLists ?? this.priceLists,
    selectedPriceList: clearPriceList
        ? null
        : selectedPriceList ?? this.selectedPriceList,
    variants: variants ?? this.variants,
    pricesByPriceList: pricesByPriceList ?? this.pricesByPriceList,
    priceListLoadFailures: priceListLoadFailures ?? this.priceListLoadFailures,
    currenciesById: currenciesById ?? this.currenciesById,
    showMissingPriceOnly: showMissingPriceOnly ?? this.showMissingPriceOnly,
    showBaseCurrencyPrices:
        showBaseCurrencyPrices ?? this.showBaseCurrencyPrices,
    rulePrices: rulePrices ?? this.rulePrices,
    applicableRules: applicableRules ?? this.applicableRules,
    priceAlerts: priceAlerts ?? this.priceAlerts,
    ruleAssignments: ruleAssignments ?? this.ruleAssignments,
    ruleAssignmentsUnavailable:
        ruleAssignmentsUnavailable ?? this.ruleAssignmentsUnavailable,
    priceAlertsUnavailable:
        priceAlertsUnavailable ?? this.priceAlertsUnavailable,
    rulePricingUnavailable:
        rulePricingUnavailable ?? this.rulePricingUnavailable,
    applicableRulesUnavailable:
        applicableRulesUnavailable ?? this.applicableRulesUnavailable,
    pricingDetailUnavailable:
        pricingDetailUnavailable ?? this.pricingDetailUnavailable,
    selectedVariantIds: selectedVariantIds ?? this.selectedVariantIds,
    failure: clearFailure ? null : failure ?? this.failure,
    successMessage: clearSuccess ? null : successMessage ?? this.successMessage,
    successMessageArgs: clearSuccess
        ? null
        : successMessageArgs ?? this.successMessageArgs,
    currencyDecimalPlaces: clearCurrencyMetadata
        ? null
        : currencyDecimalPlaces ?? this.currencyDecimalPlaces,
    currencyRoundingMethod: clearCurrencyMetadata
        ? null
        : currencyRoundingMethod ?? this.currencyRoundingMethod,
    currencyRoundingIncrement: clearCurrencyMetadata
        ? null
        : currencyRoundingIncrement ?? this.currencyRoundingIncrement,
    baseCurrency: clearBaseCurrency ? null : baseCurrency ?? this.baseCurrency,
    exchangeRate: clearExchangeRate ? null : exchangeRate ?? this.exchangeRate,
    exchangeRateIsPriceToBase:
        exchangeRateIsPriceToBase ?? this.exchangeRateIsPriceToBase,
    ruleOutcome: clearRuleOutcome ? null : ruleOutcome ?? this.ruleOutcome,
    marketCosts: marketCosts ?? this.marketCosts,
    marketCostAvailable: marketCostAvailable ?? this.marketCostAvailable,
    marketCostHistory: clearMarketCostHistory
        ? const []
        : marketCostHistory ?? this.marketCostHistory,
    marketCostHistoryVariantId: clearMarketCostHistory
        ? null
        : marketCostHistoryVariantId ?? this.marketCostHistoryVariantId,
    approvedExchangeRates: approvedExchangeRates ?? this.approvedExchangeRates,
  );

  @override
  List<Object?> get props => [
    loading,
    saving,
    productName,
    productNameLoading,
    productNameFailure,
    priceLists,
    selectedPriceList,
    variants,
    pricesByPriceList,
    priceListLoadFailures,
    currenciesById,
    showMissingPriceOnly,
    showBaseCurrencyPrices,
    rulePrices,
    applicableRules,
    priceAlerts,
    ruleAssignments,
    ruleAssignmentsUnavailable,
    priceAlertsUnavailable,
    rulePricingUnavailable,
    applicableRulesUnavailable,
    pricingDetailUnavailable,
    selectedVariantIds,
    failure,
    successMessage,
    successMessageArgs,
    currencyDecimalPlaces,
    currencyRoundingMethod,
    currencyRoundingIncrement,
    baseCurrency,
    exchangeRate,
    exchangeRateIsPriceToBase,
    ruleOutcome,
    marketCosts,
    marketCostAvailable,
    marketCostHistory,
    marketCostHistoryVariantId,
    approvedExchangeRates,
  ];
}

class ProductPricingCubit extends Cubit<ProductPricingState> {
  ProductPricingCubit({
    required int productId,
    required ProductPricingRepository productPricing,
    ProductMarketCostRepository? marketCostPricing,
    AccountingCostOperations? costs,
  }) : _productId = productId,
       _productPricing = productPricing,
       _marketCostPricing = marketCostPricing,
       _costs = costs,
       super(const ProductPricingState(loading: true));

  final int _productId;
  final ProductPricingRepository _productPricing;
  final ProductMarketCostRepository? _marketCostPricing;
  final AccountingCostOperations? _costs;
  int _loadGeneration = 0;
  int _marketCostHistoryGeneration = 0;
  int _productNameGeneration = 0;

  Future<void> load() async {
    if (isClosed) return;
    final generation = ++_loadGeneration;
    final nameGeneration = ++_productNameGeneration;
    emit(
      state.copyWith(
        loading: true,
        productNameLoading: true,
        clearProductNameFailure: true,
        clearFailure: true,
        clearSuccess: true,
        clearRuleOutcome: true,
        priceListLoadFailures: const {},
      ),
    );
    unawaited(_loadProductName(nameGeneration));
    final lists = await _productPricing.getActivePriceLists();
    if (isClosed || generation != _loadGeneration) return;
    await lists.fold<Future<void>>(
      (failure) async => emit(state.copyWith(loading: false, failure: failure)),
      (items) async {
        final active = items.where((item) => item.isActive).toList();
        if (active.isEmpty) {
          emit(
            state.copyWith(
              loading: false,
              priceLists: active,
              clearPriceList: true,
              variants: const [],
              pricesByPriceList: const {},
              priceListLoadFailures: const {},
            ),
          );
          return;
        }
        final selected = active.firstWhere(
          (item) => item.id == state.selectedPriceList?.id,
          orElse: () => active.firstWhere(
            (item) => item.isDefault,
            orElse: () => active.first,
          ),
        );
        emit(state.copyWith(priceLists: active, selectedPriceList: selected));
        await _loadCurrencyMetadata(
          selected.currencyId,
          generation: generation,
        );
        if (isClosed || generation != _loadGeneration) return;
        await _loadVariants(selected.id, generation: generation);
      },
    );
  }

  Future<void> _loadProductName(int generation) async {
    final result = await _productPricing.getProductName(_productId);
    if (isClosed || generation != _productNameGeneration) return;
    result.fold(
      (failure) => emit(
        state.copyWith(productNameLoading: false, productNameFailure: failure),
      ),
      (name) => emit(
        state.copyWith(
          productName: name,
          productNameLoading: false,
          clearProductNameFailure: true,
        ),
      ),
    );
  }

  Future<void> retryProductName() async {
    if (state.productNameLoading || isClosed) return;
    final generation = ++_productNameGeneration;
    emit(
      state.copyWith(productNameLoading: true, clearProductNameFailure: true),
    );
    await _loadProductName(generation);
  }

  Future<void> reloadAndCheckRule(int ruleId) async {
    final selected = state.selectedPriceList;
    if (selected == null) return;
    final generation = ++_loadGeneration;
    final previousWinners = state.applicableRules
        .where((rule) => rule.isWinning)
        .toList();
    final previousWinner = previousWinners.isEmpty
        ? null
        : previousWinners.first.ruleId;
    emit(
      state.copyWith(loading: true, clearFailure: true, clearRuleOutcome: true),
    );
    await _loadVariants(selected.id, generation: generation);
    if (isClosed || generation != _loadGeneration) return;
    final winningRules = state.applicableRules
        .where((rule) => rule.isWinning)
        .toList();
    final winner = winningRules.isEmpty ? null : winningRules.first;
    final nextWinner = winner?.ruleId;
    final didWin = nextWinner == ruleId && previousWinner != ruleId;
    emit(
      state.copyWith(
        ruleOutcome: ProductRuleOutcome(
          didWin
              ? ProductRuleOutcomeKind.won
              : ProductRuleOutcomeKind.overridden,
          winningRuleName: winner?.ruleName,
        ),
      ),
    );
  }

  Future<void> selectPriceList(ProductPricingPriceList list) async {
    if (state.saving || !state.priceLists.any((item) => item.id == list.id))
      return;
    final generation = ++_loadGeneration;
    emit(
      state.copyWith(
        selectedPriceList: list,
        loading: true,
        variants: const [],
        rulePrices: const [],
        applicableRules: const [],
        priceAlerts: const [],
        ruleAssignments: const [],
        pricesByPriceList: const {},
        priceListLoadFailures: const {},
        selectedVariantIds: const {},
        showBaseCurrencyPrices: false,
        clearRuleOutcome: true,
        clearSuccess: true,
      ),
    );
    await _loadCurrencyMetadata(list.currencyId, generation: generation);
    if (isClosed || generation != _loadGeneration) return;
    await _loadVariants(list.id, generation: generation);
  }

  Future<void> _loadCurrencyMetadata(
    int currencyId, {
    required int generation,
  }) async {
    emit(
      state.copyWith(
        clearCurrencyMetadata: true,
        clearBaseCurrency: true,
        clearExchangeRate: true,
      ),
    );
    final result = await _productPricing.getCurrencies();
    if (isClosed || generation != _loadGeneration) return;
    final items = result.fold(
      (_) => <ProductPricingCurrency>[],
      (rows) => rows,
    );
    final currenciesById = {for (final item in items) item.id: item};
    final selectedRows = items.where((item) => item.id == currencyId).toList();
    final baseRows = items.where((item) => item.isBase).toList();
    final selected = selectedRows.isEmpty ? null : selectedRows.first;
    final base = baseRows.isEmpty ? null : baseRows.first;
    String? rate;
    var rateIsPriceToBase = true;
    final ratesResult = await _productPricing.getLatestApprovedExchangeRates();
    if (isClosed || generation != _loadGeneration) return;
    final approvedRates = ratesResult.fold(
      (_) => <ProductPricingExchangeRate>[],
      (rates) => rates,
    );
    if (base != null && base.id == currencyId) {
      rate = '1';
    } else if (base != null) {
      final now = DateTime.now().toUtc();
      final matching =
          approvedRates
              .where(
                (item) =>
                    !item.rateDate.toUtc().isAfter(now) &&
                    ((item.fromCurrencyId == currencyId &&
                            item.toCurrencyId == base.id) ||
                        (item.fromCurrencyId == base.id &&
                            item.toCurrencyId == currencyId)),
              )
              .toList()
            ..sort((a, b) => b.rateDate.compareTo(a.rateDate));
      if (matching.isNotEmpty) {
        final latest = matching.first;
        rate = latest.rate;
        rateIsPriceToBase = latest.fromCurrencyId == currencyId;
      }
    }
    emit(
      state.copyWith(
        currenciesById: currenciesById,
        currencyDecimalPlaces: selected?.decimalPlaces,
        currencyRoundingMethod: selected?.roundingMethod,
        currencyRoundingIncrement: selected?.roundingIncrement,
        baseCurrency: base,
        clearBaseCurrency: base == null,
        exchangeRate: rate,
        clearExchangeRate: rate == null,
        exchangeRateIsPriceToBase: rateIsPriceToBase,
        approvedExchangeRates: approvedRates,
      ),
    );
  }

  Future<void> _loadVariants(int priceListId, {int? generation}) async {
    final requestGeneration = generation ?? _loadGeneration;
    if (isClosed ||
        requestGeneration != _loadGeneration ||
        state.selectedPriceList?.id != priceListId) {
      return;
    }
    final activeLists = state.priceLists;
    final pricingResults = await Future.wait(
      activeLists.map(
        (list) => _productPricing.getProductPricing(_productId, list.id),
      ),
    );
    if (isClosed ||
        requestGeneration != _loadGeneration ||
        state.selectedPriceList?.id != priceListId)
      return;
    final rulePricesResult = await _productPricing.getProductRulePricing(
      _productId,
      priceListId,
    );
    if (isClosed ||
        requestGeneration != _loadGeneration ||
        state.selectedPriceList?.id != priceListId)
      return;
    final applicableRulesResult = await _productPricing
        .getProductApplicableRules(_productId, priceListId);
    if (isClosed ||
        requestGeneration != _loadGeneration ||
        state.selectedPriceList?.id != priceListId)
      return;

    final priceAlertsResult = await _productPricing.getProductPriceAlerts(
      _productId,
      priceListId,
    );
    if (isClosed ||
        requestGeneration != _loadGeneration ||
        state.selectedPriceList?.id != priceListId)
      return;

    final assignmentsResult = await _productPricing.getProductRuleAssignments(
      _productId,
    );
    if (isClosed ||
        requestGeneration != _loadGeneration ||
        state.selectedPriceList?.id != priceListId)
      return;
    final marketRepository = _marketCostPricing;
    final probeVariant = pricingResults
        .expand(
          (result) =>
              result.fold((_) => <ProductVariantPricing>[], (rows) => rows),
        )
        .firstOrNull
        ?.variantId;
    final marketHistoryProbe = marketRepository == null || probeVariant == null
        ? null
        : await marketRepository.getVariantMarketCostHistory(probeVariant);
    final marketCostsResult =
        marketRepository == null || marketHistoryProbe?.isRight() != true
        ? null
        : await marketRepository.getProductMarketCosts(_productId);
    if (isClosed ||
        requestGeneration != _loadGeneration ||
        state.selectedPriceList?.id != priceListId)
      return;

    final pricesByList = <int, List<ProductVariantPricing>>{};
    final failedLists = <int>{};
    Failure? selectedFailure;
    for (var index = 0; index < activeLists.length; index++) {
      pricingResults[index].fold((failure) {
        failedLists.add(activeLists[index].id);
        if (activeLists[index].id == priceListId) selectedFailure = failure;
      }, (rows) => pricesByList[activeLists[index].id] = rows);
    }
    final selectedRows = pricesByList[priceListId];
    final detailsResult = selectedRows == null
        ? null
        : await _productPricing.getProductPricingDetail(
            _productId,
            priceListId,
          );
    if (isClosed ||
        requestGeneration != _loadGeneration ||
        state.selectedPriceList?.id != priceListId)
      return;
    final detailByVariant =
        detailsResult?.fold(
          (_) => <int, ProductPricingDetail>{},
          (rows) => {for (final row in rows) row.variantId: row},
        ) ??
        const <int, ProductPricingDetail>{};
    final rowsWithDetails = selectedRows?.map((row) {
      final detail = detailByVariant[row.variantId];
      return detail == null
          ? row
          : row.copyWith(
              sku: detail.sku,
              effectivePrice: detail.effectivePrice,
              effectiveCurrencyId: detail.effectiveCurrencyId,
              priceSource: detail.priceSource,
              manualPrice: detail.manualPrice,
              manualPriceId: detail.manualPriceId,
              originalAmount: detail.originalAmount,
              originalCurrencyId: detail.originalCurrencyId,
              entrySource: detail.entrySource,
              fixedNonBase: detail.fixedNonBase,
            );
    }).toList();
    final marketCosts =
        marketCostsResult?.fold((_) => <ProductMarketCost>[], (rows) => rows) ??
        const <ProductMarketCost>[];
    final marketCostAvailable = marketCostsResult?.isRight() ?? false;

    if (selectedRows == null) {
      emit(
        state.copyWith(
          loading: false,
          variants: const [],
          pricesByPriceList: pricesByList,
          priceListLoadFailures: failedLists,
          failure: selectedFailure,
          rulePricingUnavailable: rulePricesResult.isLeft(),
          applicableRulesUnavailable: applicableRulesResult.isLeft(),
          priceAlerts: const [],
          priceAlertsUnavailable: priceAlertsResult.isLeft(),
          ruleAssignments: const [],
          ruleAssignmentsUnavailable: assignmentsResult.isLeft(),
          pricingDetailUnavailable: detailsResult?.isLeft() ?? false,
          marketCosts: marketCosts,
          marketCostAvailable: marketCostAvailable,
        ),
      );
      return;
    }
    final rulePrices = rulePricesResult.fold(
      (_) => <ProductRulePricing>[],
      (rows) => rows,
    );
    final applicableRules = applicableRulesResult.fold(
      (_) => <ProductApplicableRule>[],
      (rows) => rows,
    );
    final priceAlerts = priceAlertsResult.fold(
      (_) => <ProductPriceAlert>[],
      (rows) => rows,
    );
    final ruleAssignments = assignmentsResult.fold(
      (_) => <ProductRuleAssignment>[],
      (rows) => rows,
    );
    emit(
      state.copyWith(
        loading: false,
        variants: rowsWithDetails!,
        pricesByPriceList: {...pricesByList, priceListId: rowsWithDetails},
        priceListLoadFailures: failedLists,
        rulePrices: rulePrices,
        applicableRules: applicableRules,
        priceAlerts: priceAlerts,
        ruleAssignments: ruleAssignments,
        ruleAssignmentsUnavailable: assignmentsResult.isLeft(),
        priceAlertsUnavailable: priceAlertsResult.isLeft(),
        rulePricingUnavailable: rulePricesResult.isLeft(),
        applicableRulesUnavailable: applicableRulesResult.isLeft(),
        pricingDetailUnavailable: detailsResult?.isLeft() ?? false,
        marketCosts: marketCosts,
        marketCostAvailable: marketCostAvailable,
        clearFailure: true,
      ),
    );
  }

  void toggleBaseCurrencyPrices() => emit(
    state.copyWith(showBaseCurrencyPrices: !state.showBaseCurrencyPrices),
  );

  void toggleMissingPriceFilter() => emit(
    state.copyWith(
      showMissingPriceOnly: !state.showMissingPriceOnly,
      selectedVariantIds: const {},
    ),
  );

  void setSelectedVariantIds(Set<int> ids) =>
      emit(state.copyWith(selectedVariantIds: ids));

  void clearSelection() => emit(state.copyWith(selectedVariantIds: const {}));

  void toggleVariant(int id) {
    final next = Set<int>.of(state.selectedVariantIds);
    if (!next.add(id)) next.remove(id);
    emit(state.copyWith(selectedVariantIds: next));
  }

  void selectAll() => emit(
    state.copyWith(
      selectedVariantIds: state.variants.map((item) => item.variantId).toSet(),
    ),
  );

  Future<List<ProductCostPreview>?> previewCostChange(
    List<int> ids,
    String cost,
  ) async {
    if (ids.isEmpty) return const [];
    final costs = _costs;
    if (costs == null) return null;
    final result = await costs.previewChange(variantIds: ids, newCost: cost);
    if (isClosed) return null;
    return result.fold(
      (failure) {
        emit(state.copyWith(failure: failure));
        return null;
      },
      (preview) => preview
          .map(
            (row) => ProductCostPreview(
              variantId: row.variantId,
              quantityOnHand: row.quantityOnHand,
              oldAverageCost: row.oldAverageCost,
              newAverageCost: row.newAverageCost,
              valuationDelta: row.valuationDelta,
            ),
          )
          .toList(),
    );
  }

  Future<void> setModelCost(String cost, int currencyId, String reason) async {
    if (state.saving) return;
    emit(state.copyWith(saving: true, clearFailure: true, clearSuccess: true));
    final result =
        await (_costs?.setModelCost(
              productId: _productId,
              cost: cost,
              currencyId: currencyId,
              reason: reason,
            ) ??
            Future.value(const Left<Failure, Unit>(PermissionFailure())));
    if (isClosed) return;
    await result.fold<Future<void>>(
      (failure) async => emit(state.copyWith(saving: false, failure: failure)),
      (_) async {
        emit(
          state.copyWith(
            saving: false,
            successMessage: ProductPricingSuccess.costSaved,
          ),
        );
        final list = state.selectedPriceList;
        if (list != null) await _loadVariants(list.id);
      },
    );
  }

  Future<void> setVariantCost(
    int variantId,
    String cost,
    int currencyId,
    String reason,
  ) async {
    if (state.saving) return;
    emit(state.copyWith(saving: true, clearFailure: true, clearSuccess: true));
    final result =
        await (_costs?.setVariantCost(
              variantId: variantId,
              cost: cost,
              currencyId: currencyId,
              reason: reason,
            ) ??
            Future.value(const Left<Failure, Unit>(PermissionFailure())));
    if (isClosed) return;
    await result.fold<Future<void>>(
      (failure) async => emit(state.copyWith(saving: false, failure: failure)),
      (_) async {
        emit(
          state.copyWith(
            saving: false,
            successMessage: ProductPricingSuccess.costSaved,
          ),
        );
        final list = state.selectedPriceList;
        if (list != null) await _loadVariants(list.id);
      },
    );
  }

  Future<void> setVariantsCost(
    List<int> ids,
    String cost,
    int currencyId,
    String reason,
  ) async {
    if (state.saving) return;
    if (!AppConfig.workPanelCostBatch || _costs == null) {
      emit(state.copyWith(failure: const PermissionFailure()));
      return;
    }
    emit(state.copyWith(saving: true, clearFailure: true, clearSuccess: true));
    final result = await _costs.setVariantsCost(
      variantIds: ids,
      cost: cost,
      currencyId: currencyId,
      reason: reason,
    );
    if (isClosed) return;
    await result.fold<Future<void>>(
      (failure) async => emit(state.copyWith(saving: false, failure: failure)),
      (_) async {
        emit(
          state.copyWith(
            saving: false,
            successMessage: ProductPricingSuccess.costSaved,
          ),
        );
        final list = state.selectedPriceList;
        if (list != null) await _loadVariants(list.id);
      },
    );
  }

  Future<void> loadVariantMarketCostHistory(int variantId) async {
    final repository = _marketCostPricing;
    if (repository == null) return;
    final generation = ++_marketCostHistoryGeneration;
    emit(state.copyWith(clearMarketCostHistory: true, clearFailure: true));
    final result = await repository.getVariantMarketCostHistory(variantId);
    if (isClosed || generation != _marketCostHistoryGeneration) return;
    result.fold(
      (failure) =>
          emit(state.copyWith(failure: failure, clearMarketCostHistory: true)),
      (rows) => emit(
        state.copyWith(
          marketCostHistory: rows,
          marketCostHistoryVariantId: variantId,
        ),
      ),
    );
  }

  void clearMarketCostHistory() {
    if (isClosed) return;
    emit(state.copyWith(clearMarketCostHistory: true, clearFailure: true));
  }

  Future<void> setVariantsMarketCost(
    List<int> ids,
    String amount,
    int currencyId,
    String reason,
  ) async {
    final repository = _marketCostPricing;
    if (repository == null || ids.isEmpty || state.saving) return;
    _marketCostHistoryGeneration++;
    emit(state.copyWith(saving: true, clearFailure: true, clearSuccess: true));
    final result = await repository.setVariantsMarketCost(
      ids,
      amount,
      currencyId,
      reason,
    );
    if (isClosed) return;
    await result.fold<Future<void>>(
      (failure) async => emit(state.copyWith(saving: false, failure: failure)),
      (_) async {
        emit(
          state.copyWith(
            saving: false,
            successMessage: ProductPricingSuccess.marketCostSaved,
            selectedVariantIds: const {},
            clearMarketCostHistory: true,
          ),
        );
        final list = state.selectedPriceList;
        if (list != null) await _loadVariants(list.id);
      },
    );
  }

  Future<void> setPrice(
    List<int> ids,
    String amount, {
    required int currencyId,
    int? priceListId,
  }) async {
    final selectedList = state.selectedPriceList;
    final targetList = state.priceLists
        .where((item) => item.id == (priceListId ?? selectedList?.id))
        .firstOrNull;
    if (selectedList == null ||
        targetList == null ||
        state.saving ||
        ids.isEmpty)
      return;
    emit(state.copyWith(saving: true, clearFailure: true, clearSuccess: true));
    final result = await _productPricing.setVariantsPrice(
      ids,
      targetList.id,
      amount,
      currencyId,
    );
    if (isClosed) return;
    await result.fold<Future<void>>(
      (failure) async => emit(state.copyWith(saving: false, failure: failure)),
      (mutation) async {
        emit(
          state.copyWith(
            saving: false,
            successMessage: ProductPricingSuccess.pricesSaved,
            successMessageArgs: {
              'count': mutation.updatedCount.toString(),
              'list': targetList.name,
            },
            selectedVariantIds: const {},
          ),
        );
        await _loadVariants(selectedList.id);
      },
    );
  }

  Future<void> changePricesByPercentage(
    List<int> ids,
    int priceListId,
    String percentage,
  ) async {
    final selectedList = state.selectedPriceList;
    final targetList = state.priceLists
        .where((item) => item.id == priceListId)
        .firstOrNull;
    final rows =
        state.pricesByPriceList[priceListId] ?? const <ProductVariantPricing>[];
    if (selectedList == null ||
        targetList == null ||
        ids.isEmpty ||
        state.saving)
      return;
    late final Decimal factor;
    try {
      final change = Decimal.parse(percentage);
      if (change <= Decimal.parse('-100') || change > Decimal.parse('1000'))
        return;
      factor = Decimal.parse('1') + (change * Decimal.parse('0.01'));
    } catch (_) {
      return;
    }
    final updates = <Future<dynamic>>[];
    for (final row in rows.where((item) => ids.contains(item.variantId))) {
      final current = row.effectivePrice;
      if (current == null || current.trim().isEmpty) continue;
      final next = Decimal.parse(current) * factor;
      updates.add(
        _productPricing.setVariantsPrice(
          [row.variantId],
          targetList.id,
          next.toString(),
          row.effectiveCurrencyId ?? targetList.currencyId,
        ),
      );
    }
    if (updates.isEmpty) return;
    emit(state.copyWith(saving: true, clearFailure: true, clearSuccess: true));
    final results = await Future.wait(updates);
    if (isClosed) return;
    Failure? firstFailure;
    var updatedCount = 0;
    for (final result in results) {
      result.fold(
        (failure) => firstFailure ??= failure,
        (mutation) => updatedCount =
            (updatedCount + mutation.updatedCount.toInt()).toInt(),
      );
    }
    await _loadVariants(selectedList.id);
    if (isClosed) return;
    final failure = firstFailure ?? state.failure;
    emit(
      state.copyWith(
        saving: false,
        failure: failure,
        clearFailure: failure == null,
        successMessage: failure == null
            ? ProductPricingSuccess.pricesSaved
            : null,
        successMessageArgs: failure == null
            ? {'count': updatedCount.toString(), 'list': targetList.name}
            : null,
        clearSuccess: failure != null,
      ),
    );
  }

  Future<void> copyPricesFromList(
    List<int> ids, {
    required int sourcePriceListId,
    required int targetPriceListId,
  }) async {
    final selectedList = state.selectedPriceList;
    final sourceList = state.priceLists
        .where((item) => item.id == sourcePriceListId)
        .firstOrNull;
    final targetList = state.priceLists
        .where((item) => item.id == targetPriceListId)
        .firstOrNull;
    final sourceRows =
        state.pricesByPriceList[sourcePriceListId] ??
        const <ProductVariantPricing>[];
    if (selectedList == null ||
        sourceList == null ||
        targetList == null ||
        sourceList.id == targetList.id ||
        ids.isEmpty ||
        state.saving)
      return;
    final updates = <Future<dynamic>>[];
    for (final row in sourceRows.where(
      (item) => ids.contains(item.variantId),
    )) {
      final amount = row.effectivePrice;
      if (amount == null || amount.trim().isEmpty) continue;
      updates.add(
        _productPricing.setVariantsPrice(
          [row.variantId],
          targetList.id,
          amount,
          row.effectiveCurrencyId ?? sourceList.currencyId,
        ),
      );
    }
    if (updates.isEmpty) return;
    emit(state.copyWith(saving: true, clearFailure: true, clearSuccess: true));
    final results = await Future.wait(updates);
    if (isClosed) return;
    Failure? firstFailure;
    var updatedCount = 0;
    for (final result in results) {
      result.fold(
        (failure) => firstFailure ??= failure,
        (mutation) => updatedCount =
            (updatedCount + mutation.updatedCount.toInt()).toInt(),
      );
    }
    await _loadVariants(selectedList.id);
    if (isClosed) return;
    final failure = firstFailure ?? state.failure;
    emit(
      state.copyWith(
        saving: false,
        failure: failure,
        clearFailure: failure == null,
        successMessage: failure == null
            ? ProductPricingSuccess.pricesSaved
            : null,
        successMessageArgs: failure == null
            ? {'count': updatedCount.toString(), 'list': targetList.name}
            : null,
        clearSuccess: failure != null,
      ),
    );
  }

  Future<void> saveMatrixPrices(
    Map<String, List<int>> priceGroups,
    List<int> clearIds, {
    required int currencyId,
  }) async {
    final list = state.selectedPriceList;
    if (list == null || state.saving) return;
    final actions = [
      for (final entry in priceGroups.entries)
        if (entry.value.isNotEmpty)
          _productPricing.setVariantsPrice(
            entry.value,
            list.id,
            entry.key,
            currencyId,
          ),
      if (clearIds.isNotEmpty)
        _productPricing.clearVariantsPrice(clearIds, list.id),
    ];
    if (actions.isEmpty) return;
    emit(state.copyWith(saving: true, clearFailure: true, clearSuccess: true));
    final results = await Future.wait(actions);
    if (isClosed) return;
    Failure? firstFailure;
    for (final result in results) {
      result.fold((failure) => firstFailure ??= failure, (_) {});
    }
    await _loadVariants(list.id);
    if (isClosed) return;
    final reloadFailure = state.failure;
    final failure = firstFailure ?? reloadFailure;
    emit(
      state.copyWith(
        saving: false,
        failure: failure,
        clearFailure: failure == null,
        successMessage: failure == null
            ? ProductPricingSuccess.pricesSaved
            : null,
        clearSuccess: failure != null,
      ),
    );
  }

  Future<void> clearAutomatic(List<int> ids, {int? priceListId}) async {
    final selectedList = state.selectedPriceList;
    final targetList = state.priceLists
        .where((item) => item.id == (priceListId ?? selectedList?.id))
        .firstOrNull;
    if (selectedList == null ||
        targetList == null ||
        state.saving ||
        ids.isEmpty)
      return;
    emit(state.copyWith(saving: true, clearFailure: true, clearSuccess: true));
    final result = await _productPricing.clearVariantsPrice(ids, targetList.id);
    if (isClosed) return;
    await result.fold<Future<void>>(
      (failure) async => emit(state.copyWith(saving: false, failure: failure)),
      (mutation) async {
        emit(
          state.copyWith(
            saving: false,
            successMessage: ProductPricingSuccess.automaticRestored,
            successMessageArgs: {
              'count': mutation.updatedCount.toString(),
              'list': targetList.name,
            },
            selectedVariantIds: const {},
          ),
        );
        await _loadVariants(selectedList.id);
      },
    );
  }
}
