import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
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
      final confirmed = await showConfirmDialog(
        context,
        titleKey: ProductPricingKeys.copyModelPrice,
        messageKey: ProductPricingKeys.scheduledWarning,
        severity: ConfirmDialogSeverity.warning,
      );
      if (!confirmed || !context.mounted) return;
    }
    if (ProductPricingFormatters.wouldBeBelowCost(
      modelPrice, [variant], exchangeRate, rateIsPriceToBase,
    )) {
      final confirmed = await showConfirmDialog(
        context,
        titleKey: ProductPricingKeys.copyModelPrice,
        messageKey: ProductPricingKeys.belowCost,
        severity: ConfirmDialogSeverity.warning,
      );
      if (!confirmed || !context.mounted) return;
    }
    final list = context.read<ProductPricingCubit>().state.selectedPriceList;
    if (list == null) return;
    await context.read<ProductPricingCubit>().setPrice([variant.variantId], modelPrice, currencyId: list.currencyId);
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
    final scheduled = variants.where((item) => ids.contains(item.variantId) && item.hasFuturePrice).length;
    final amount = await showAppFormDialog<String>(
      context,
      (_) => _ProductPriceForm(
        list: list,
        decimalPlaces: decimalPlaces,
        roundingMethod: roundingMethod,
        roundingIncrement: roundingIncrement,
        scheduledCount: scheduled,
        variants: variants.where((item) => ids.contains(item.variantId)).toList(),
        exchangeRate: exchangeRate,
        rateIsPriceToBase: rateIsPriceToBase,
      ),
    );
    if (amount == null || !context.mounted) return;
    await context.read<ProductPricingCubit>().setPrice(ids, amount, currencyId: list.currencyId, priceListId: list.id);
  }

  static Future<void> clearAutomatic(
    BuildContext context,
    List<int> ids,
    List<ProductVariantPricing> variants,
  ) async {
    final scheduled = variants.any((item) => ids.contains(item.variantId) && item.hasFuturePrice);
    final confirmed = await showConfirmDialog(
      context,
      titleKey: ProductPricingKeys.clearAutomatic,
      messageKey: scheduled
          ? ProductPricingKeys.scheduledWarning
          : ProductPricingKeys.clearAutomatic,
      severity: ConfirmDialogSeverity.warning,
    );
    if (confirmed && context.mounted) {
      await context.read<ProductPricingCubit>().clearAutomatic(ids);
    }
  }
}

class _ProductPriceForm extends StatefulWidget {
  const _ProductPriceForm({
    required this.list,
    required this.decimalPlaces,
    required this.roundingMethod,
    required this.roundingIncrement,
    required this.scheduledCount,
    required this.variants,
    required this.exchangeRate,
    required this.rateIsPriceToBase,
  });
  final ProductPricingPriceList list;
  final int? decimalPlaces;
  final String? roundingMethod;
  final String? roundingIncrement;
  final int scheduledCount;
  final List<ProductVariantPricing> variants;
  final String? exchangeRate;
  final bool rateIsPriceToBase;

  @override
  State<_ProductPriceForm> createState() => _ProductPriceFormState();
}

class _ProductPriceFormState extends State<_ProductPriceForm> {
  final _amount = TextEditingController();
  ProductPricingKeys? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    try {
      if (!Money.parse(_amount.text.trim(), widget.list.currencyId).isPositive) {
        setState(() => _error = ProductPricingKeys.amountRequired);
        return;
      }
    } catch (_) {
      setState(() => _error = ProductPricingKeys.amountRequired);
      return;
    }
    Navigator.of(context).pop(_amount.text.trim());
  }

  @override
  Widget build(BuildContext context) => AppFormDialog(
    titleKey: ProductPricingKeys.enterPrice,
    onSave: _save,
    saveEnabled: _amount.text.trim().isNotEmpty,
    dirty: _amount.text.trim().isNotEmpty,
    errorKey: _error,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.raw(
          ProductPricingKeys.priceEditImpact.tr(
            context: context,
            namedArgs: {
              'count': widget.variants.length.toString(),
              'manual': widget.variants.where((row) => row.manualPrice != null).length.toString(),
              'scheduled': widget.scheduledCount.toString(),
            },
          ),
        ),
        AppTextField(
          controller: _amount,
          labelKey: ProductPricingKeys.amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textDirection: TextDirection.ltr,
          onChanged: (_) => setState(() => _error = null),
        ),
        if (widget.decimalPlaces != null &&
            (ProductPricingFormatters.tryDecimal(_amount.text)?.compareTo(Decimal.zero) ?? 0) > 0)
          Directionality(
            textDirection: TextDirection.ltr,
            child: AppText.raw(ProductPricingKeys.roundedPreview.tr(
              context: context,
              namedArgs: {'amount': ProductPricingFormatters.formatPrice(
                context, _amount.text, widget.list, widget.decimalPlaces,
                widget.roundingMethod, widget.roundingIncrement,
              )},
            )),
          ),
        if (widget.scheduledCount > 0)
          const InlineBanner(messageKey: ProductPricingKeys.scheduledWarning, variant: InlineBannerVariant.warning),
        if (ProductPricingFormatters.wouldBeBelowCost(
          _amount.text, widget.variants, widget.exchangeRate, widget.rateIsPriceToBase,
        ))
          const InlineBanner(messageKey: ProductPricingKeys.belowCost, variant: InlineBannerVariant.warning),
      ],
    ),
  );
}
