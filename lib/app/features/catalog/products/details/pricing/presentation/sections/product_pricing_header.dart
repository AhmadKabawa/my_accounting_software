import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_shell_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';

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

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: context.ui.size.width(
            AppComponentSize.filterControlWidth,
            mode: ResponsiveMode.adaptiveOnly,
          ),
        ),
        child: SharedCatalogMultiSelectPicker<int>(
                label: selectedPriceListIds.isEmpty
            ? ProductPricingKeys.allListsView.tr(context: context)
            : ProductPricingKeys.priceList.tr(context: context),
        options: [
          for (final item in state.priceLists)
            SharedCatalogPickerOption<int>(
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
        selected: selectedPriceListIds.isEmpty
            ? state.priceLists.map((item) => item.id).toList(growable: false)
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
      if (state.priceAlerts.isNotEmpty || state.priceAlertsUnavailable) ...[
        SizedBox(width: context.ui.spacing.sm),
        Tooltip(
          message: onOpenAlerts == null
              ? SalesUnitsKeys.controlUnavailable.tr(context: context)
              : SalesUnitsShellKeys.alertsCount.tr(
                  context: context,
                  namedArgs: {'count': state.priceAlerts.length.toString()},
                ),
          child: InkWell(
            onTap: onOpenAlerts,
            borderRadius: BorderRadius.circular(AppRadius.md.of(context)),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppBadge(
                label: SalesUnitsShellKeys.alertsCount,
                labelArgs: {'count': state.priceAlerts.length.toString()},
                tone: AppBadgeTone.warning,
                size: AppBadgeSize.small,
              ),
            ),
          ),
        ),
      ],
    ],
  );
}
