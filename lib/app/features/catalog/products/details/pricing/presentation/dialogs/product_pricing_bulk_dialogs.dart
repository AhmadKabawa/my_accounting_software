import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

Future<ProductPricingPriceList?> choosePricingPriceList(
  BuildContext context,
  List<ProductPricingPriceList> lists, {
  required AppKey title,
  int? excludedId,
}) async {
  final options = lists
      .where((item) => item.id != excludedId)
      .toList(growable: false);
  if (options.isEmpty) return null;
  var selectedId = options.first.id;
  return showDialog<ProductPricingPriceList>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setState) => AlertDialog(
        title: Text(title.tr(context: dialogContext)),
        content: DropdownButtonFormField<int>(
          value: selectedId,
          isExpanded: true,
          items: [
            for (final option in options)
              DropdownMenuItem(
                value: option.id,
                child: Text('${option.name} · ${option.currencyCode}'),
              ),
          ],
          onChanged: (value) {
            if (value != null) setState(() => selectedId = value);
          },
        ),
        actions: [
          AppButton(
            ProductPricingKeys.cancel,
            variant: AppButtonVariant.outlined,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),

          AppButton(
            ProductPricingKeys.confirm,
            onPressed: () => Navigator.of(
              dialogContext,
            ).pop(options.firstWhere((item) => item.id == selectedId)),
          ),
        ],
      ),
    ),
  );
}

Future<String?> askPricingPercentage(BuildContext context) async {
  final controller = TextEditingController();
  final result = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(
        ProductPricingKeys.percentageChange.tr(context: dialogContext),
      ),
      content: AppTextField(
        controller: controller,
        labelKey: ProductPricingKeys.percentagePrompt,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
      ),
      actions: [
        AppButton(
          ProductPricingKeys.cancel,
          variant: AppButtonVariant.outlined,
          onPressed: () => Navigator.of(dialogContext).pop(),
        ),
        AppButton(
          ProductPricingKeys.confirm,
          onPressed: () {
            final value = num.tryParse(controller.text.trim());
            if (value == null || value <= -100 || value > 1000) return;
            Navigator.of(dialogContext).pop(controller.text.trim());
          },
        ),
      ],
    ),
  );
  controller.dispose();
  return result;
}
