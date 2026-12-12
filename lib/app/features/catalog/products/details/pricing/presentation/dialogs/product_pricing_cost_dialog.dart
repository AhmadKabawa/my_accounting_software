import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class ProductPricingCostDialog {
  static Future<void> edit(
    BuildContext context,
    List<int> ids,
    int? variantId,
    ProductPricingCurrency currency,
  ) async {
    if (ids.isEmpty) return;
    final amountController = TextEditingController();
    final reasonController = TextEditingController();
    String? validationError;
    StateSetter? refreshDialog;
    final values = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: AppText(variantId == null ? ProductPricingKeys.modelCost : ProductPricingKeys.variantCost, type: AppTextType.titleMedium),
        content: StatefulBuilder(
          builder: (dialogContext, refresh) {
            refreshDialog = refresh;
            return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              AppTextField(controller: amountController, labelKey: ProductPricingKeys.cost, keyboardType: const TextInputType.numberWithOptions(decimal: true), textDirection: TextDirection.ltr),
              AppTextField(controller: reasonController, labelKey: ProductPricingKeys.reason, maxLines: 2),
              AppText.raw(currency.symbol ?? currency.code, type: AppTextType.bodySmall),
              if (validationError != null) AppText.raw(validationError!),
            ]);
          },
        ),
        actions: [
          AppButton(ProductPricingKeys.cancel, onPressed: () => Navigator.of(dialogContext).pop(), variant: AppButtonVariant.secondary),
          AppButton(ProductPricingKeys.saveCost, onPressed: () {
            final amount = amountController.text.trim();
            final reason = reasonController.text.trim();
            try {
              if (!Money.parse(amount, currency.id).isPositive) {
                refreshDialog?.call(() => validationError = ProductPricingKeys.amountRequired.tr(context: context));
                return;
              }
            } catch (_) {
              refreshDialog?.call(() => validationError = ProductPricingKeys.amountRequired.tr(context: context));
              return;
            }
            if (reason.isEmpty) {
              refreshDialog?.call(() => validationError = ProductPricingKeys.reasonRequired.tr(context: context));
              return;
            }
            Navigator.of(dialogContext).pop({'amount': amount, 'reason': reason});
          }),
        ],
      ),
    );
    amountController.dispose();
    reasonController.dispose();
    if (values == null || !context.mounted) return;
    final cubit = context.read<ProductPricingCubit>();
    final preview = await cubit.previewCostChange(ids, values['amount']!);
    if (preview == null || !context.mounted) return;
    final stockRows = preview.where((row) {
      final quantity = ProductPricingFormatters.tryDecimal(row.quantityOnHand) ?? Decimal.zero;
      return quantity.compareTo(Decimal.zero) > 0;
    }).toList();
    if (stockRows.isNotEmpty) {
      final totalQuantity = stockRows.fold<Decimal>(
        Decimal.zero,
        (total, row) => total + (ProductPricingFormatters.tryDecimal(row.quantityOnHand) ?? Decimal.zero),
      );
      final totalDelta = Money.sum(
        currency.id,
        stockRows.map((row) => Money.fromRaw(row.valuationDelta ?? '0', currency.id)),
      );
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const AppText(ProductPricingKeys.costPreview, type: AppTextType.titleMedium),
          content: AppText.raw(ProductPricingKeys.costPreview.tr(
            context: context,
            namedArgs: {
              'quantity': totalQuantity.toString(),
              'delta': ProductPricingFormatters.formatLookupMoney(dialogContext, totalDelta.amount.toString(), currency),
            },
          )),
          actions: [
            AppButton(ProductPricingKeys.cancel, onPressed: () => Navigator.of(dialogContext).pop(false), variant: AppButtonVariant.secondary),
            AppButton(ProductPricingKeys.confirm, onPressed: () => Navigator.of(dialogContext).pop(true)),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
    }
    if (variantId == null) {
      await cubit.setModelCost(values['amount']!, currency.id, values['reason']!);
    } else {
      await cubit.setVariantCost(variantId, values['amount']!, currency.id, values['reason']!);
    }
  }

}
