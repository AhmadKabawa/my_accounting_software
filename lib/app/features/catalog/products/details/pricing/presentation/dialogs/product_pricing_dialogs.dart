import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_price_form.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class ProductPricingDialogs {
  static Future<void> copyModelPrice(
    BuildContext context,
    ProductVariantPricing variant,
    String modelPrice,
    String? exchangeRate,
    bool rateIsPriceToBase,
  ) async {
    final pricingState = context.read<ProductPricingCubit>().state;
    final list = pricingState.selectedPriceList;
    final baseCurrency = pricingState.baseCurrency;
    if (list == null || baseCurrency == null) return;
    if (variant.hasFuturePrice) {
      final confirmed = await showConfirmDialog(
        context,
        titleKey: ProductPricingKeys.copyModelPrice,
        messageKey: ProductPricingKeys.scheduledWarning,
        severity: ConfirmDialogSeverity.warning,
      );
      if (!confirmed || !context.mounted) return;
    }
    if (ProductPricingFormatters.wouldBeBelowCost(
      modelPrice,
      [variant],
      exchangeRate,
      rateIsPriceToBase,
    )) {
      final confirmed = await showConfirmDialog(
        context,
        titleKey: ProductPricingKeys.copyModelPrice,
        messageKey: ProductPricingKeys.belowCost,
        severity: ConfirmDialogSeverity.warning,
      );
      if (!confirmed || !context.mounted) return;
    }
    await context.read<ProductPricingCubit>().setPrice(
      [variant.variantId],
      modelPrice,
      currencyId: baseCurrency.id,
    );
  }

  static Future<void> editPrice(
    BuildContext context,
    List<int> ids,
    List<ProductVariantPricing> variants,
    ProductPricingPriceList list,
    int? decimalPlaces,
    String? roundingMethod,
    String? roundingIncrement,
    String? exchangeRate,
    bool rateIsPriceToBase,
  ) async {
    if (ids.isEmpty) return;
    final cubit = context.read<ProductPricingCubit>();
    final pricingState = cubit.state;
    if (pricingState.baseCurrency == null) return;
    final scheduled = variants
        .where((item) => ids.contains(item.variantId) && item.hasFuturePrice)
        .length;
    final result = await showAppFormDialog<(String, int)>(
      context,
      (_) => ProductPriceForm(
        list: list,
        decimalPlaces: decimalPlaces,
        roundingMethod: roundingMethod,
        roundingIncrement: roundingIncrement,
        scheduledCount: scheduled,
        variants: variants
            .where((item) => ids.contains(item.variantId))
            .toList(),
        exchangeRate: exchangeRate,
        rateIsPriceToBase: rateIsPriceToBase,
        currencies: pricingState.currenciesById.values
            .where((item) => item.isActive)
            .toList(),
        baseCurrencyId: pricingState.baseCurrency?.id,
      ),
    );
    if (result == null || !context.mounted) return;
    await cubit.setPrice(
      ids,
      result.$1,
      currencyId: result.$2,
      priceListId: list.id,
    );
  }

  static Future<void> clearAutomatic(
    BuildContext context,
    List<int> ids,
    List<ProductVariantPricing> variants, {
    ProductPricingPriceList? list,
  }) async {
    final affectedIds = variants
        .where(
          (item) => ids.contains(item.variantId) && item.manualPrice != null,
        )
        .map((item) => item.variantId)
        .toList(growable: false);
    if (affectedIds.isEmpty) return;
    final scheduled = variants.any(
      (item) => affectedIds.contains(item.variantId) && item.hasFuturePrice,
    );
    final confirmed = await showConfirmDialog(
      context,
      titleKey: ProductPricingKeys.clearAutomatic,
      messageKey: ProductPricingKeys.clearAutomaticImpact,
      messageArgs: {
        'count': affectedIds.length.toString(),
        'list':
            list?.name ??
            context.read<ProductPricingCubit>().state.selectedPriceList?.name ??
            '',
      },
      impactKeys: scheduled
          ? const [ProductPricingKeys.scheduledWarning]
          : const [],
      severity: ConfirmDialogSeverity.warning,
    );
    if (confirmed && context.mounted) {
      await context.read<ProductPricingCubit>().clearAutomatic(
        affectedIds,
        priceListId: list?.id,
      );
    }
  }
}

