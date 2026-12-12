import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';

class ProductPricingState extends Equatable {
  const ProductPricingState({
    this.loading = false,
    this.saving = false,
    this.priceLists = const [],
    this.selectedPriceList,
    this.variants = const [],
    this.selectedVariantIds = const {},
    this.failure,
    this.successMessage,
    this.currencyDecimalPlaces,
    this.currencyRoundingMethod,
    this.currencyRoundingIncrement,
    this.baseCurrency,
    this.exchangeRate,
    this.exchangeRateIsPriceToBase = true,
    this.ruleOutcome,
  });
  final bool loading;
  final bool saving;
  final List<ProductPricingPriceList> priceLists;
  final ProductPricingPriceList? selectedPriceList;
  final List<ProductVariantPricing> variants;
  final Set<int> selectedVariantIds;
  final Failure? failure;
  final String? successMessage;
  final int? currencyDecimalPlaces;
  final String? currencyRoundingMethod;
  final String? currencyRoundingIncrement;
  final ProductPricingCurrency? baseCurrency;
  final String? exchangeRate;
  final bool exchangeRateIsPriceToBase;
  final String? ruleOutcome;

  ProductPricingState copyWith({
    bool? loading, bool? saving, List<ProductPricingPriceList>? priceLists,
    ProductPricingPriceList? selectedPriceList, bool clearPriceList = false,
    List<ProductVariantPricing>? variants, Set<int>? selectedVariantIds,
    Failure? failure, bool clearFailure = false,
    String? successMessage, bool clearSuccess = false, int? currencyDecimalPlaces,
    String? ruleOutcome, bool clearRuleOutcome = false,
    String? currencyRoundingMethod, String? currencyRoundingIncrement,
    ProductPricingCurrency? baseCurrency, bool clearBaseCurrency = false,
    bool clearCurrencyMetadata = false, String? exchangeRate, bool clearExchangeRate = false,
    bool? exchangeRateIsPriceToBase,
  }) => ProductPricingState(
    loading: loading ?? this.loading,
    saving: saving ?? this.saving,
    priceLists: priceLists ?? this.priceLists,
    selectedPriceList: clearPriceList ? null : selectedPriceList ?? this.selectedPriceList,
    variants: variants ?? this.variants,
    selectedVariantIds: selectedVariantIds ?? this.selectedVariantIds,
    failure: clearFailure ? null : failure ?? this.failure,
    successMessage: clearSuccess ? null : successMessage ?? this.successMessage,
    currencyDecimalPlaces: clearCurrencyMetadata ? null : currencyDecimalPlaces ?? this.currencyDecimalPlaces,
    currencyRoundingMethod: clearCurrencyMetadata ? null : currencyRoundingMethod ?? this.currencyRoundingMethod,
    currencyRoundingIncrement: clearCurrencyMetadata ? null : currencyRoundingIncrement ?? this.currencyRoundingIncrement,
    baseCurrency: clearBaseCurrency ? null : baseCurrency ?? this.baseCurrency,
    exchangeRate: clearExchangeRate ? null : exchangeRate ?? this.exchangeRate,
    exchangeRateIsPriceToBase: exchangeRateIsPriceToBase ?? this.exchangeRateIsPriceToBase,
    ruleOutcome: clearRuleOutcome ? null : ruleOutcome ?? this.ruleOutcome,
  );

  @override
  List<Object?> get props => [loading, saving, priceLists, selectedPriceList, variants, selectedVariantIds, failure, successMessage, currencyDecimalPlaces, currencyRoundingMethod, currencyRoundingIncrement, baseCurrency, exchangeRate, exchangeRateIsPriceToBase, ruleOutcome];
}

class ProductPricingCubit extends Cubit<ProductPricingState> {
  ProductPricingCubit({
    required int productId,
    required ProductPricingRepository productPricing,
  }) : _productId = productId, _productPricing = productPricing, super(const ProductPricingState(loading: true));

  final int _productId;
  final ProductPricingRepository _productPricing;

  Future<void> load() async {
    if (isClosed) return;
    emit(state.copyWith(loading: true, clearFailure: true, clearSuccess: true, clearRuleOutcome: true));
    final lists = await _productPricing.getActivePriceLists();
    if (isClosed) return;
    await lists.fold<Future<void>>(
      (failure) async => emit(state.copyWith(loading: false, failure: failure)),
      (items) async {
        final active = items.where((item) => item.isActive).toList();
        if (active.isEmpty) {
          emit(state.copyWith(loading: false, priceLists: active, clearPriceList: true, variants: const []));
          return;
        }
        final selected = active.firstWhere(
          (item) => item.id == state.selectedPriceList?.id,
          orElse: () => active.firstWhere((item) => item.isDefault, orElse: () => active.first),
        );
        emit(state.copyWith(priceLists: active, selectedPriceList: selected));
        await _loadCurrencyMetadata(selected.currencyId);
        await _loadVariants(selected.id);
      },
    );
  }

  Future<void> reloadAndCheckRule(int ruleId) async {
    final selected = state.selectedPriceList;
    if (selected == null) return;
    emit(state.copyWith(loading: true, clearFailure: true, clearRuleOutcome: true));
    await _loadVariants(selected.id);
    if (isClosed) return;
    final winners = state.variants.where((item) => item.winningRuleId == ruleId).toList();
    if (winners.isNotEmpty) {
      emit(state.copyWith(ruleOutcome: 'winner'));
      return;
    }
    final overridden = state.variants.where((item) => item.winningRuleName != null).toList();
    emit(state.copyWith(ruleOutcome: overridden.isEmpty ? 'not_winner' : 'overridden:${overridden.first.winningRuleName}'));
  }

  Future<void> selectPriceList(ProductPricingPriceList list) async {
    if (state.saving || !state.priceLists.any((item) => item.id == list.id)) return;
    emit(state.copyWith(selectedPriceList: list, loading: true, selectedVariantIds: const {}, clearRuleOutcome: true, clearSuccess: true));
    await _loadCurrencyMetadata(list.currencyId);
    await _loadVariants(list.id);
  }

  Future<void> _loadCurrencyMetadata(int currencyId) async {
    emit(state.copyWith(
      clearCurrencyMetadata: true,
      clearBaseCurrency: true,
      clearExchangeRate: true,
    ));
    final result = await _productPricing.getCurrencies();
    if (isClosed) return;
    final items = result.fold((_) => <ProductPricingCurrency>[], (rows) => rows);
    final selectedRows = items.where((item) => item.id == currencyId).toList();
    final baseRows = items.where((item) => item.isBase).toList();
    final selected = selectedRows.isEmpty ? null : selectedRows.first;
    final base = baseRows.isEmpty ? null : baseRows.first;
    String? rate;
    var rateIsPriceToBase = true;
    if (base != null && base.id == currencyId) {
      rate = '1';
    } else if (base != null) {
      final ratesResult = await _productPricing.getLatestApprovedExchangeRates();
      if (isClosed) return;
      ratesResult.fold((_) {}, (rates) {
        final now = DateTime.now().toUtc();
        final matching = rates.where((item) =>
          !item.rateDate.toUtc().isAfter(now) &&
          ((item.fromCurrencyId == currencyId && item.toCurrencyId == base.id) ||
           (item.fromCurrencyId == base.id && item.toCurrencyId == currencyId))
        ).toList()..sort((a, b) => b.rateDate.compareTo(a.rateDate));
        if (matching.isNotEmpty) {
          final latest = matching.first;
          rate = latest.rate;
          rateIsPriceToBase = latest.fromCurrencyId == currencyId;
        }
      });
    }
    emit(state.copyWith(
      currencyDecimalPlaces: selected?.decimalPlaces,
      currencyRoundingMethod: selected?.roundingMethod,
      currencyRoundingIncrement: selected?.roundingIncrement,
      baseCurrency: base,
      clearBaseCurrency: base == null,
      exchangeRate: rate,
      clearExchangeRate: rate == null,
      exchangeRateIsPriceToBase: rateIsPriceToBase,
    ));
  }

  Future<void> _loadVariants(int priceListId) async {
    final result = await _productPricing.getProductPricing(_productId, priceListId);
    if (isClosed) return;
    result.fold(
      (failure) => emit(state.copyWith(loading: false, failure: failure)),
      (variants) => emit(state.copyWith(loading: false, variants: variants, clearFailure: true)),
    );
  }

  void toggleVariant(int id) {
    final next = Set<int>.of(state.selectedVariantIds);
    if (!next.add(id)) next.remove(id);
    emit(state.copyWith(selectedVariantIds: next));
  }

  void selectAll() => emit(state.copyWith(
    selectedVariantIds: state.variants.map((item) => item.variantId).toSet(),
  ));

  Future<List<ProductCostPreview>?> previewCostChange(List<int> ids, String cost) async {
    if (ids.isEmpty) return const [];
    final result = await _productPricing.previewCostChange(ids, cost);
    if (isClosed) return null;
    return result.fold((failure) {
      emit(state.copyWith(failure: failure));
      return null;
    }, (preview) => preview);
  }

  Future<void> setModelCost(String cost, int currencyId, String reason) async {
    if (state.saving) return;
    emit(state.copyWith(saving: true, clearFailure: true, clearSuccess: true));
    final result = await _productPricing.setModelCost(_productId, cost, currencyId, reason);
    if (isClosed) return;
    await result.fold<Future<void>>(
      (failure) async => emit(state.copyWith(saving: false, failure: failure)),
      (_) async {
        emit(state.copyWith(saving: false, successMessage: 'cost'));
        final list = state.selectedPriceList;
        if (list != null) await _loadVariants(list.id);
      },
    );
  }

  Future<void> setVariantCost(int variantId, String cost, int currencyId, String reason) async {
    if (state.saving) return;
    emit(state.copyWith(saving: true, clearFailure: true, clearSuccess: true));
    final result = await _productPricing.setVariantCost(variantId, cost, currencyId, reason);
    if (isClosed) return;
    await result.fold<Future<void>>(
      (failure) async => emit(state.copyWith(saving: false, failure: failure)),
      (_) async {
        emit(state.copyWith(saving: false, successMessage: 'cost'));
        final list = state.selectedPriceList;
        if (list != null) await _loadVariants(list.id);
      },
    );
  }

  Future<void> setPrice(List<int> ids, String amount) async {
    final list = state.selectedPriceList;
    if (list == null || state.saving || ids.isEmpty) return;
    emit(state.copyWith(saving: true, clearFailure: true, clearSuccess: true));
    final result = await _productPricing.setVariantsPrice(ids, list.id, amount);
    if (isClosed) return;
    await result.fold<Future<void>>(
      (failure) async => emit(state.copyWith(saving: false, failure: failure)),
      (_) async {
        emit(state.copyWith(saving: false, successMessage: 'saved', selectedVariantIds: const {}));
        await _loadVariants(list.id);
      },
    );
  }

  Future<void> clearAutomatic(List<int> ids) async {
    final list = state.selectedPriceList;
    if (list == null || state.saving || ids.isEmpty) return;
    emit(state.copyWith(saving: true, clearFailure: true, clearSuccess: true));
    final result = await _productPricing.clearVariantsPrice(ids, list.id);
    if (isClosed) return;
    await result.fold<Future<void>>(
      (failure) async => emit(state.copyWith(saving: false, failure: failure)),
      (_) async {
        emit(state.copyWith(saving: false, successMessage: 'cleared', selectedVariantIds: const {}));
        await _loadVariants(list.id);
      },
    );
  }
}
