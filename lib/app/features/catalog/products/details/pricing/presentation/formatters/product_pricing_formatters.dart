import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

enum RulePriceComparison { manualHigher, manualLower, matches, unavailable }

class ProductPricingFormatters {
  static const int minimumModelPriceSamples = 2;
  static final Decimal percentageBase = Decimal.fromInt(100);

  static String formatLookupMoney(
    BuildContext context,
    String? amount,
    ProductPricingCurrency? currency,
  ) {
    if (amount == null)
      return ProductPricingKeys.notAvailable.tr(context: context);
    if (currency == null || currency.decimalPlaces == null) {
      return amount;
    }
    try {
      final method = roundingMethod(currency.roundingMethod);
      final rounding = MoneyRounding(
        decimalPlaces: currency.decimalPlaces!,
        roundingIncrement:
            tryDecimal(currency.roundingIncrement ?? '0') ?? Decimal.zero,
        method: method,
      );
      final raw = Money.fromRaw(amount, currency.id);
      final rounded = Money(rounding.apply(raw.amount), currency.id);
      return AppMoneyText.format(
        rounded,
        currency: CurrencyDisplay(
          currencyId: currency.id,
          decimalPlaces: currency.decimalPlaces!,
          roundingMethod: method,
          label: currency.symbol ?? currency.code,
        ),
      );
    } catch (_) {
      return amount;
    }
  }

  static String formatBaseCurrencyApproximation(
    BuildContext context,
    String? amount,
    ProductPricingCurrency? baseCurrency,
    String? exchangeRate,
    bool rateIsPriceToBase, {
    bool isAlreadyBaseCurrency = false,
  }) {
    if (isAlreadyBaseCurrency && amount != null) {
      return ProductPricingKeys.approximatePrice.tr(
        context: context,
        namedArgs: {
          'amount': baseCurrency == null
              ? amount
              : formatLookupMoney(context, amount, baseCurrency),
        },
      );
    }
    final value = amount == null ? null : tryDecimal(amount);
    final rate = exchangeRate == null ? null : tryDecimal(exchangeRate);
    if (value == null ||
        rate == null ||
        rate <= Decimal.zero ||
        baseCurrency == null) {
      return ProductPricingKeys.missingRate.tr(context: context);
    }
    final converted = rateIsPriceToBase
        ? value * rate
        : (value / rate).toDecimal(scaleOnInfinitePrecision: 18);
    final formatted = formatLookupMoney(
      context,
      converted.toString(),
      baseCurrency,
    );
    return ProductPricingKeys.approximatePrice.tr(
      context: context,
      namedArgs: {'amount': formatted},
    );
  }

  static String formatPrice(
    BuildContext context,
    String? amount,
    ProductPricingPriceList list,
    int? decimalPlaces,
    String? roundingMethodCode,
    String? roundingIncrement,
  ) {
    if (amount == null)
      return ProductPricingKeys.missingPrice.tr(context: context);
    if (decimalPlaces == null) return amount;
    try {
      final method = roundingMethod(roundingMethodCode);
      final rounding = MoneyRounding(
        decimalPlaces: decimalPlaces,
        roundingIncrement: tryDecimal(roundingIncrement ?? '0') ?? Decimal.zero,
        method: method,
      );
      final rawMoney = Money.fromRaw(amount, list.currencyId);
      final roundedMoney = Money(
        rounding.apply(rawMoney.amount),
        list.currencyId,
      );
      return AppMoneyText.format(
        roundedMoney,
        currency: CurrencyDisplay(
          currencyId: list.currencyId,
          decimalPlaces: decimalPlaces,
          roundingMethod: method,
          label: list.currencyCode,
        ),
      );
    } catch (_) {
      return amount;
    }
  }

  /// Calculates margin after converting the selling price into base currency.
  /// A missing/invalid cost, non-positive selling price or unavailable FX rate
  /// yields null instead of a misleading zero or division by zero.
  static String? calculateMarginPercent({
    required String? sellingPrice,
    required String? costInBaseCurrency,
    required bool priceIsBaseCurrency,
    String? exchangeRate,
    bool rateIsPriceToBase = true,
  }) {
    final price = sellingPrice == null ? null : tryDecimal(sellingPrice);
    final cost = costInBaseCurrency == null
        ? null
        : tryDecimal(costInBaseCurrency);
    if (price == null || cost == null || price <= Decimal.zero) return null;
    Decimal basePrice = price;
    if (!priceIsBaseCurrency) {
      final rate = exchangeRate == null ? null : tryDecimal(exchangeRate);
      if (rate == null || rate <= Decimal.zero) return null;
      basePrice = rateIsPriceToBase
          ? price * rate
          : (price / rate).toDecimal(scaleOnInfinitePrecision: 18);
    }
    if (basePrice <= Decimal.zero) return null;
    final ratio = ((basePrice - cost) / basePrice).toDecimal(
      scaleOnInfinitePrecision: 18,
    );
    return (ratio * percentageBase).toString();
  }

  /// Formats percentage values consistently for RTL layouts and keeps the
  /// numeric run isolated in LTR with one decimal place.
  static String formatMargin(BuildContext context, String? value) {
    final parsed = value == null ? null : tryDecimal(value);
    if (parsed == null) {
      return ProductPricingKeys.notAvailable.tr(context: context);
    }
    return '\u2066${parsed.toStringAsFixed(1)}%\u2069';
  }

  static String? formatRuleEquation(
    BuildContext context,
    String? method,
    String? percentage,
  ) {
    final parsed = percentage == null ? null : tryDecimal(percentage);
    if (parsed == null) return null;
    final formatted = '${parsed.toStringAsFixed(1)}%';
    return switch (method?.toLowerCase()) {
      'markup' => ProductPricingKeys.equationMarkup.tr(
        context: context,
        namedArgs: {'percentage': formatted},
      ),
      'margin' => ProductPricingKeys.equationMargin.tr(
        context: context,
        namedArgs: {'percentage': formatted},
      ),
      _ => null,
    };
  }

  static RulePriceComparison compareManualToRule(String? manual, String? rule) {
    final manualValue = manual == null ? null : tryDecimal(manual);
    final ruleValue = rule == null ? null : tryDecimal(rule);
    if (manualValue == null || ruleValue == null)
      return RulePriceComparison.unavailable;
    final comparison = manualValue.compareTo(ruleValue);
    if (comparison > 0) return RulePriceComparison.manualHigher;
    if (comparison < 0) return RulePriceComparison.manualLower;
    return RulePriceComparison.matches;
  }

  static String formatRuleDifference(
    BuildContext context,
    String? manual,
    String? rule,
    ProductPricingPriceList list,
    int? decimalPlaces,
    String? roundingMethodCode,
    String? roundingIncrement,
  ) {
    final manualValue = manual == null ? null : tryDecimal(manual);
    final ruleValue = rule == null ? null : tryDecimal(rule);
    if (manualValue == null || ruleValue == null || ruleValue == Decimal.zero) {
      return ProductPricingKeys.notAvailable.tr(context: context);
    }
    final difference = manualValue - ruleValue;
    final percentage = difference * percentageBase / ruleValue;
    final amount = formatPrice(
      context,
      difference.abs().toString(),
      list,
      decimalPlaces,
      roundingMethodCode,
      roundingIncrement,
    );
    final sign = difference > Decimal.zero
        ? '+'
        : difference < Decimal.zero
        ? '−'
        : '';
    return '\u2066$sign$amount (${percentage.toDouble().toStringAsFixed(1)}%)\u2069';
  }

  static bool wouldBeBelowCost(
    String amount,
    Iterable<ProductVariantPricing> rows,
    String? exchangeRate,
    bool rateIsPriceToBase,
  ) {
    final newPrice = tryDecimal(amount);
    if (newPrice == null) return false;
    for (final row in rows) {
      final currentPrice = tryDecimal(row.effectivePrice ?? '');
      final margin = tryDecimal(row.profitMargin ?? '');
      if (currentPrice != null && margin != null) {
        final adjustedPrice = newPrice * percentageBase;
        final adjustedCost = currentPrice * (percentageBase - margin);
        if (adjustedPrice.compareTo(adjustedCost) < 0) return true;
        continue;
      }
      final baseCost = tryDecimal(
        row.averageCost ?? row.lastPurchaseCost ?? '',
      );
      final rate = tryDecimal(exchangeRate ?? '');
      if (baseCost != null &&
          rate != null &&
          rate.compareTo(Decimal.zero) > 0) {
        final below = rateIsPriceToBase
            ? (newPrice * rate).compareTo(baseCost) < 0
            : newPrice.compareTo(baseCost * rate) < 0;
        if (below) return true;
      }
    }
    return false;
  }

  static MoneyRoundingMethod roundingMethod(String? value) {
    try {
      return MoneyRoundingMethod.fromCode(value ?? 'HALF_UP');
    } catch (_) {
      return MoneyRoundingMethod.halfUp;
    }
  }

  static Decimal? tryDecimal(String value) {
    try {
      return Decimal.parse(value);
    } catch (_) {
      return null;
    }
  }

  static String? inferModelPrice(List<ProductVariantPricing> variants) {
    final counts = <String, int>{};
    for (final row in variants) {
      final price = row.manualPrice;
      if (price != null && price.trim().isNotEmpty) {
        counts.update(price, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    if (counts.isEmpty) return null;
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (sorted.first.value < minimumModelPriceSamples ||
        (sorted.length > 1 && sorted.first.value == sorted[1].value)) {
      return null;
    }
    return sorted.first.key;
  }

  static bool isNegative(String value) {
    final parsed = num.tryParse(value);
    return parsed != null && parsed < 0;
  }

  static String source(BuildContext context, String value) =>
      switch (value.toUpperCase()) {
        'MANUAL' => ProductPricingKeys.manual.tr(context: context),
        'RULE' || 'AUTOMATIC' => ProductPricingKeys.rule.tr(context: context),
        'NO_RATE' => ProductPricingKeys.missingRate.tr(context: context),
        'NONE' ||
        'NO_PRICE' => ProductPricingKeys.missingPrice.tr(context: context),
        _ => value,
      };
}
