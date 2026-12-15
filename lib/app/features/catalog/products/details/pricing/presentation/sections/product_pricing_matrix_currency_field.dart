import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class ProductPricingMatrixCurrencyField extends StatelessWidget {
  const ProductPricingMatrixCurrencyField({
    super.key,
    required this.currencyId,
    required this.currencies,
    required this.baseCurrencyId,
    required this.onChanged,
  });

  final int? currencyId;
  final List<ProductPricingCurrency> currencies;
  final int? baseCurrencyId;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const AppText(ProductPricingKeys.currency),
      AppChipSelect<int>(
        multiple: false,
        options: [
          for (final currency in currencies)
            AppChipOption(
              value: currency.id,
              label: '${currency.label} (${currency.code})',
            ),
        ],
        selected: currencyId == null ? const {} : {currencyId!},
        onChanged: (values) {
          if (values.isNotEmpty) onChanged(values.first);
        },
      ),
      if (currencyId != null && currencyId != baseCurrencyId)
        const InlineBanner(
          messageKey: ProductPricingKeys.fixedNonBaseWarning,
          variant: InlineBannerVariant.warning,
        ),
    ],
  );
}
