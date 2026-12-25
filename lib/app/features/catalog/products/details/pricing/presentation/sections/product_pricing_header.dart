import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button_style.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_shell_keys.dart';

class ProductPricingHeader extends StatelessWidget {
  const ProductPricingHeader({
    super.key,
    required this.state,
    required this.selectedPriceListIds,
    required this.onPriceListIdsChanged,
    this.onOpenAlerts,
  });

  final ProductPricingState state;
  final Set<int> selectedPriceListIds;
  final ValueChanged<Set<int>> onPriceListIdsChanged;
  final VoidCallback? onOpenAlerts;

  int get _warningCount =>
      state.priceAlerts.length +
      (state.priceAlertsUnavailable ? 1 : 0) +
      (state.pricingDetailUnavailable ? 1 : 0) +
      (state.rulePricingUnavailable || state.applicableRulesUnavailable
          ? 1
          : 0) +
      (state.exchangeRate == null ||
              state.variants.any(
                (row) => row.priceSource.toUpperCase() == 'NO_RATE',
              )
          ? 1
          : 0);

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: context.ui.size.width(
              AppComponentSize.filterControlWidth,
              mode: ResponsiveMode.adaptiveOnly,
            ),
          ),
          child: SharedCatalogMultiSelectPicker<int>(
            singleLine: true,
            label: selectedPriceListIds.isEmpty
                ? ProductPricingKeys.allListsView.tr(context: context)
                : ProductPricingKeys.priceList.tr(context: context),
            options: [
              for (final item in state.priceLists)
                SharedCatalogPickerOption<int>(
                  value: item.id,
                  label: ProductPricingKeys.priceListOption.tr(
                    context: context,
                    namedArgs: {
                      'name': item.name,
                      'currency': item.currencyCode,
                    },
                  ),
                  subtitle: item.isDefault
                      ? ProductPricingKeys.defaultList.tr(context: context)
                      : item.priceType,
                ),
            ],
            selected: selectedPriceListIds.isEmpty
                ? state.priceLists
                      .map((item) => item.id)
                      .toList(growable: false)
                : selectedPriceListIds.toList(growable: false),
            showSelectAll: true,
            onChanged: (values) {
              final selected = values.toSet();
              onPriceListIdsChanged(
                selected.length == state.priceLists.length ? <int>{} : selected,
              );
            },
          ),
        ),
      ),
      if (_warningCount > 0) ...[
        SizedBox(width: context.ui.spacing.sm),
        AppButton.raw(
          SalesUnitsShellKeys.alertsCount.tr(
            context: context,
            namedArgs: {'count': _warningCount.toString()},
          ),
          variant: AppButtonVariant.outlined,
          size: AppButtonSize.small,
          icon: AppIcons.warning,
          onPressed: onOpenAlerts,
        ),
      ],
    ],
  );
}
