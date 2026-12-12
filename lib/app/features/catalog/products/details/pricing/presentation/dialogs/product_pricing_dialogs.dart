import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class ProductPricingDialogs {
  static Future<void> copyModelPrice(
    BuildContext context,
    ProductVariantPricing variant,
    String modelPrice,
    String? exchangeRate,
    bool rateIsPriceToBase,
  ) async {
    if (variant.hasFuturePrice) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const AppText(ProductPricingKeys.copyModelPrice, type: AppTextType.titleMedium),
          content: const InlineBanner(messageKey: ProductPricingKeys.scheduledWarning, variant: InlineBannerVariant.warning),
          actions: [
            AppButton(ProductPricingKeys.cancel, onPressed: () => Navigator.of(dialogContext).pop(false), variant: AppButtonVariant.secondary),
            AppButton(ProductPricingKeys.confirm, onPressed: () => Navigator.of(dialogContext).pop(true)),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
    }
    if (ProductPricingFormatters.wouldBeBelowCost(modelPrice, [variant], exchangeRate, rateIsPriceToBase)) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const AppText(ProductPricingKeys.copyModelPrice, type: AppTextType.titleMedium),
          content: const InlineBanner(messageKey: ProductPricingKeys.belowCost, variant: InlineBannerVariant.warning),
          actions: [
            AppButton(ProductPricingKeys.cancel, onPressed: () => Navigator.of(dialogContext).pop(false), variant: AppButtonVariant.secondary),
            AppButton(ProductPricingKeys.confirm, onPressed: () => Navigator.of(dialogContext).pop(true)),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
    }
    await context.read<ProductPricingCubit>().setPrice([variant.variantId], modelPrice);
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
    final controller = TextEditingController();
    String? validationError;
    StateSetter? refreshDialog;
    final scheduled = variants.where((item) => ids.contains(item.variantId) && item.hasFuturePrice).length;
    final amount = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const AppText(ProductPricingKeys.enterPrice, type: AppTextType.titleMedium),
        content: StatefulBuilder(
          builder: (dialogContext, refresh) {
            refreshDialog = refresh;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: controller,
                  labelKey: ProductPricingKeys.amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textDirection: TextDirection.ltr,
                  onChanged: (_) => refresh(() {}),
                ),
                if (validationError != null) AppText.raw(validationError!),
                if (decimalPlaces != null &&
                    (ProductPricingFormatters.tryDecimal(controller.text)?.compareTo(Decimal.zero) ?? 0) > 0)
                  AppText.raw(ProductPricingKeys.roundedPreview.tr(
                    context: dialogContext,
                    namedArgs: {
                      'amount': ProductPricingFormatters.formatPrice(
                        dialogContext, controller.text, list, decimalPlaces, roundingMethod, roundingIncrement,
                      ),
                    },
                  )),
                if (scheduled > 0)
                  const InlineBanner(messageKey: ProductPricingKeys.scheduledWarning, variant: InlineBannerVariant.warning),
                if (ProductPricingFormatters.wouldBeBelowCost(
                  controller.text,
                  variants.where((item) => ids.contains(item.variantId)),
                  exchangeRate,
                  rateIsPriceToBase,
                ))
                  const InlineBanner(messageKey: ProductPricingKeys.belowCost, variant: InlineBannerVariant.warning),
              ],
            );
          },
        ),
        actions: [
          AppButton(ProductPricingKeys.cancel, onPressed: () => Navigator.of(dialogContext).pop(), variant: AppButtonVariant.secondary),
          AppButton(ProductPricingKeys.confirm, onPressed: () {
            try {
              if (!Money.parse(controller.text.trim(), list.currencyId).isPositive) {
                refreshDialog?.call(() => validationError = ProductPricingKeys.amountRequired.tr(context: context));
                return;
              }
            } catch (_) {
              refreshDialog?.call(() => validationError = ProductPricingKeys.amountRequired.tr(context: context));
              return;
            }
            Navigator.of(dialogContext).pop(controller.text.trim());
          }),
        ],
      ),
    );
    controller.dispose();
    if (amount == null || !context.mounted) return;
    await context.read<ProductPricingCubit>().setPrice(ids, amount);
  }

  static Future<void> clearAutomatic(
    BuildContext context,
    List<int> ids,
    List<ProductVariantPricing> variants,
  ) async {
    final scheduled = variants.any((item) => ids.contains(item.variantId) && item.hasFuturePrice);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const AppText(ProductPricingKeys.clearAutomatic, type: AppTextType.titleMedium),
        content: scheduled
            ? const InlineBanner(messageKey: ProductPricingKeys.scheduledWarning, variant: InlineBannerVariant.warning)
            : const AppText(ProductPricingKeys.clearAutomatic),
        actions: [
          AppButton(ProductPricingKeys.cancel, onPressed: () => Navigator.of(dialogContext).pop(false), variant: AppButtonVariant.secondary),
          AppButton(ProductPricingKeys.confirm, onPressed: () => Navigator.of(dialogContext).pop(true)),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<ProductPricingCubit>().clearAutomatic(ids);
    }
  }
}
