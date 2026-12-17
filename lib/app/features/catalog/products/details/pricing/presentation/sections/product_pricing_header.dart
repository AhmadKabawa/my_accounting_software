import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class ProductPricingHeader extends StatelessWidget {
  const ProductPricingHeader({
    super.key,
    required this.state,
    required this.selectedPriceListIds,
    required this.onPriceListIdsChanged,
    this.onPrintPriceCards,
    this.priceCardsUnsupported = false,
  });

  final ProductPricingState state;
  final Set<int> selectedPriceListIds;
  final ValueChanged<Set<int>> onPriceListIdsChanged;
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
      AppEntityPicker<int>(
        selectionMode: AppEntitySelectionMode.multi,
        label: ProductPricingKeys.priceList.tr(context: context),
        options: [
          for (final item in state.priceLists)
            AppEntityOption<int>(
              value: item.id,
              label: ProductPricingKeys.priceListOption.tr(
                context: context,
                namedArgs: {'name': item.name, 'currency': item.currencyCode},
              ),
              subtitle: item.isDefault
                  ? ProductPricingKeys.defaultList.tr(context: context)
                  : item.priceType,
            ),
        ],
        selected: selectedPriceListIds.toList(growable: false),
        showSelectAll: true,
        onChanged: (values) {
          final selected = values.toSet();
          onPriceListIdsChanged(
            selected.length == state.priceLists.length ? <int>{} : selected,
          );
        },
      ),
      if (state.selectedPriceList != null) ...[
        SizedBox(height: context.ui.spacing.sm),
        Wrap(
          spacing: AppSpacing.sm.of(context),
          children: [
            const AppBadge(label: ProductPricingKeys.baseCurrency),
            Directionality(
              textDirection: TextDirection.ltr,
              child: AppText.raw(
                state.baseCurrency?.code ?? state.selectedPriceList!.currencyCode,
              ),
            ),
            if (state.selectedPriceList!.isDefault)
              const AppBadge(label: ProductPricingKeys.defaultList),
          ],
        ),
      ],
    ],
  );
}
