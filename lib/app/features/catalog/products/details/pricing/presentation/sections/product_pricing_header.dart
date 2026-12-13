import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class ProductPricingHeader extends StatelessWidget {
  const ProductPricingHeader({super.key, required this.state, required this.onPriceListChanged, required this.onToggleBaseCurrency, this.onPrintPriceCards, this.priceCardsUnsupported = false});
  final ProductPricingState state;
  final ValueChanged<ProductPricingPriceList> onPriceListChanged;
  final VoidCallback onToggleBaseCurrency;
  final VoidCallback? onPrintPriceCards;
  final bool priceCardsUnsupported;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (onPrintPriceCards != null) ...[
        AppButton(ProductPricingKeys.priceCards, onPressed: onPrintPriceCards),
        SizedBox(height: context.ui.spacing.sm),
      ],
      if (priceCardsUnsupported) ...[
        AppText(ProductPricingKeys.priceCardsUnsupported),
        SizedBox(height: context.ui.spacing.sm),
      ],
      SearchableDropdown<ProductPricingPriceList>(
        options: state.priceLists,
        labelKey: ProductPricingKeys.priceList,
        value: state.selectedPriceList,
        optionLabel: (item) => ProductPricingKeys.priceListOption.tr(
          context: context,
          namedArgs: {'name': item.name, 'currency': item.currencyCode},
        ),
        optionSubtitle: (item) => item.isDefault
            ? ProductPricingKeys.defaultList.tr(context: context)
            : item.priceType,
        onChanged: (item) { if (item != null) onPriceListChanged(item); },
        clearable: false,
        showAllOption: false,
        mode: SearchableDropdownMode.panel,
      ),
      if (state.selectedPriceList != null) ...[
        SizedBox(height: context.ui.spacing.sm),
        Wrap(
          spacing: AppSpacing.sm.of(context),
          children: [
            const AppBadge(label: ProductPricingKeys.currency),
            Directionality(
              textDirection: TextDirection.ltr,
              child: AppText.raw(state.selectedPriceList!.currencyCode),
            ),
            if (state.selectedPriceList!.isDefault)
              const AppBadge(label: ProductPricingKeys.defaultList),
            if (state.baseCurrency != null &&
                state.selectedPriceList!.currencyId != state.baseCurrency!.id)
              AppButton(
                state.showBaseCurrencyPrices
                    ? ProductPricingKeys.showListCurrency
                    : ProductPricingKeys.showBaseCurrency,
                size: AppButtonSize.small,
                variant: AppButtonVariant.outlined,
                onPressed: state.exchangeRate == null ? null : onToggleBaseCurrency,
              ),
          ],
        ),
        if (state.baseCurrency != null &&
            state.selectedPriceList!.currencyId != state.baseCurrency!.id) ...[
          SizedBox(height: context.ui.spacing.xs),
          Directionality(
            textDirection: TextDirection.ltr,
            child: AppText.raw(
              ProductPricingKeys.exchangeRate.tr(
                context: context,
                namedArgs: {
                  'from': state.exchangeRateIsPriceToBase
                      ? state.selectedPriceList!.currencyCode
                      : state.baseCurrency!.code,
                  'rate': state.exchangeRate ??
                      ProductPricingKeys.missingRate.tr(context: context),
                  'to': state.exchangeRateIsPriceToBase
                      ? state.baseCurrency!.code
                      : state.selectedPriceList!.currencyCode,
                },
              ),
            ),
          ),
        ],
      ],
    ],
  );
}