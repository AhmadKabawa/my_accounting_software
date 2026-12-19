import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/contracts/pricing/pricing_ui_status.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';

typedef ProductRulePriceStatus = PricingUiStatus;

class ProductRulePricing {
  const ProductRulePricing({
    required this.variantId,
    this.ruleId,
    this.ruleName,
    this.ruleMethod,
    this.rulePercentage,
    this.ruleCostBasis,
    this.baseCost,
    this.rulePrice,
    required this.status,
  });
  final int variantId;
  final int? ruleId;
  final String? ruleName;
  final String? ruleMethod;
  final String? rulePercentage;
  final String? ruleCostBasis;
  final String? baseCost;
  final String? rulePrice;
  final ProductRulePriceStatus status;
}

class ProductApplicableRule {
  const ProductApplicableRule({
    required this.ruleId,
    required this.ruleName,
    required this.method,
    required this.percentage,
    required this.priority,
    required this.rank,
    required this.isWinning,
    required this.scopeType,
    this.costBasis,
  });
  final int ruleId;
  final String ruleName;
  final String method;
  final String percentage;
  final int priority;
  final int rank;
  final bool isWinning;
  final String scopeType;
  final String? costBasis;
}

class ProductVariantPricing {
  const ProductVariantPricing({
    required this.variantId,
    required this.sku,
    this.colorName,
    this.sizeName,
    required this.isActive,
    required this.quantityOnHand,
    this.manualPrice,
    this.manualPriceId,
    this.manualValidFrom,
    this.manualValidTo,
    required this.hasFuturePrice,
    this.effectivePrice,
    this.effectiveCurrencyId,
    required this.priceSource,
    this.winningRuleId,
    this.winningRuleName,
    this.lastPurchaseCost,
    this.averageCost,
    this.profitMargin,
    this.originalAmount,
    this.originalCurrencyId,
    this.entrySource,
    this.fixedNonBase = false,
  });
  final int variantId;
  final String sku;
  final String? colorName, sizeName;
  final bool isActive, hasFuturePrice;
  final String? quantityOnHand;
  final String priceSource;
  final String? manualPrice, manualValidFrom, manualValidTo, effectivePrice;
  final int? manualPriceId, effectiveCurrencyId, winningRuleId;
  final String? winningRuleName, lastPurchaseCost, averageCost, profitMargin;
  final String? originalAmount, entrySource;
  final int? originalCurrencyId;
  final bool fixedNonBase;

  ProductVariantPricing copyWith({
    String? sku,
    String? effectivePrice,
    int? effectiveCurrencyId,
    String? priceSource,
    String? manualPrice,
    int? manualPriceId,
    String? originalAmount,
    String? averageCost,
    String? lastPurchaseCost,
    String? profitMargin,
    int? originalCurrencyId,
    String? entrySource,
    bool? fixedNonBase,
  }) => ProductVariantPricing(
    variantId: variantId,
    sku: sku ?? this.sku,
    colorName: colorName,
    sizeName: sizeName,
    isActive: isActive,
    quantityOnHand: quantityOnHand,
    manualValidFrom: manualValidFrom,
    manualValidTo: manualValidTo,
    hasFuturePrice: hasFuturePrice,
    effectivePrice: effectivePrice ?? this.effectivePrice,
    effectiveCurrencyId: effectiveCurrencyId ?? this.effectiveCurrencyId,
    priceSource: priceSource ?? this.priceSource,
    manualPrice: manualPrice ?? this.manualPrice,
    manualPriceId: manualPriceId ?? this.manualPriceId,
    winningRuleId: winningRuleId,
    winningRuleName: winningRuleName,
    lastPurchaseCost: lastPurchaseCost ?? this.lastPurchaseCost,
    averageCost: averageCost ?? this.averageCost,
    profitMargin: profitMargin ?? this.profitMargin,
    originalAmount: originalAmount ?? this.originalAmount,
    originalCurrencyId: originalCurrencyId ?? this.originalCurrencyId,
    entrySource: entrySource ?? this.entrySource,
    fixedNonBase: fixedNonBase ?? this.fixedNonBase,
  );
}

class ProductPricingDetail {
  const ProductPricingDetail({
    required this.variantId,
    this.sku,
    this.effectivePrice,
    this.effectiveCurrencyId,
    this.priceSource,
    this.manualPrice,
    this.manualPriceId,
    this.originalAmount,
    this.originalCurrencyId,
    this.entrySource,
    this.fixedNonBase = false,
  });
  final int variantId;
  final String? sku,
      effectivePrice,
      priceSource,
      manualPrice,
      originalAmount,
      entrySource;
  final int? effectiveCurrencyId, manualPriceId, originalCurrencyId;
  final bool fixedNonBase;
}

class ProductRuleAssignment {
  const ProductRuleAssignment({
    required this.ruleId,
    required this.hasDirectTarget,
    this.isSystem = false,
    this.matchedVia = const [],
    this.priceListIds = const [],
    this.winningPriceListIds = const [],
  });
  final int ruleId;
  final bool hasDirectTarget;
  final bool isSystem;
  final List<String> matchedVia;
  final List<int> priceListIds;
  final List<int> winningPriceListIds;
}

class ProductPriceAlert {
  const ProductPriceAlert({
    required this.priceListId,
    required this.variantId,
    required this.alertType,
    required this.status,
    this.effectivePrice,
    this.rulePrice,
    this.difference,
  });
  final int priceListId, variantId;
  final String alertType, status;
  final String? effectivePrice, rulePrice, difference;
}

class ProductPriceMutationResult {
  const ProductPriceMutationResult({
    required this.updatedCount,
    required this.deletedFutureCount,
  });
  final int updatedCount, deletedFutureCount;
}

class ProductCostPreview {
  const ProductCostPreview({
    required this.variantId,
    required this.quantityOnHand,
    this.oldAverageCost,
    required this.newAverageCost,
    this.valuationDelta,
  });
  final int variantId;
  final String quantityOnHand, newAverageCost;
  final String? oldAverageCost, valuationDelta;
}

class ProductPricingPriceList {
  const ProductPricingPriceList({
    required this.id,
    required this.name,
    required this.currencyId,
    required this.currencyCode,
    required this.currencyName,
    required this.priceType,
    required this.isDefault,
    required this.isActive,
  });
  final int id;
  final String name;
  final int currencyId;
  final String currencyCode;
  final String currencyName;
  final String priceType;
  final bool isDefault;
  final bool isActive;
}

class ProductPricingCurrency {
  const ProductPricingCurrency({
    required this.id,
    required this.label,
    required this.code,
    required this.isActive,
    this.symbol,
    this.decimalPlaces,
    this.roundingIncrement,
    this.roundingMethod,
    this.isBase = false,
  });
  final int id;
  final String label;
  final String code;
  final bool isActive;
  final String? symbol;
  final int? decimalPlaces;
  final String? roundingIncrement;
  final String? roundingMethod;
  final bool isBase;
}

class ProductPricingExchangeRate {
  const ProductPricingExchangeRate({
    required this.fromCurrencyId,
    required this.toCurrencyId,
    required this.rate,
    required this.rateDate,
  });
  final int fromCurrencyId;
  final int toCurrencyId;
  final String rate;
  final DateTime rateDate;
}

abstract interface class ProductPricingRepository {
  Future<Either<Failure, String>> getProductName(int productId);
  Future<List<String>> getReviewAdvisoryGaps(
    int productId, {
    required bool includeCosts,
  });
  Future<Either<Failure, List<ProductVariantPricing>>> getProductPricing(
    int productId,
    int priceListId,
  );
  Future<Either<Failure, List<ProductPricingDetail>>> getProductPricingDetail(
    int productId,
    int priceListId,
  );
  Future<Either<Failure, List<ProductRulePricing>>> getProductRulePricing(
    int productId,
    int priceListId,
  );
  Future<Either<Failure, List<ProductApplicableRule>>>
  getProductApplicableRules(int productId, int priceListId);
  Future<Either<Failure, List<ProductPriceAlert>>> getProductPriceAlerts(
    int productId,
    int priceListId,
  );
  Future<Either<Failure, List<ProductRuleAssignment>>>
  getProductRuleAssignments(int productId);
  Future<Either<Failure, ProductPriceMutationResult>> setVariantsPrice(
    List<int> ids,
    int priceListId,
    String amount,
    int currencyId,
  );
  Future<Either<Failure, ProductPriceMutationResult>> clearVariantsPrice(
    List<int> ids,
    int priceListId,
  );
  Future<Either<Failure, List<ProductCostPreview>>> previewCostChange(
    List<int> ids,
    String newCost,
  );
  Future<Either<Failure, Unit>> setModelCost(
    int productId,
    String cost,
    int currencyId,
    String reason,
  );
  Future<Either<Failure, Unit>> setVariantCost(
    int variantId,
    String cost,
    int currencyId,
    String reason,
  );
  Future<Either<Failure, List<ProductPricingPriceList>>> getActivePriceLists();
  Future<Either<Failure, List<ProductPricingCurrency>>> getCurrencies();
  Future<Either<Failure, List<ProductPricingExchangeRate>>>
  getLatestApprovedExchangeRates();
}

abstract interface class PrintPricingView {
  bool get loading;
  Failure? get failure;
  List<ProductPricingPriceList> get priceLists;
  List<ProductVariantPricing> get variants;
  Map<int, ProductPricingCurrency> get currenciesById;
}
