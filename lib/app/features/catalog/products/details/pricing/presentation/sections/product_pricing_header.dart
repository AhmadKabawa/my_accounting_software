import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/catalog_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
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
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (state.priceAlerts.isNotEmpty || state.priceAlertsUnavailable)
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
      SizedBox(
        width: double.infinity,
        child: CatalogEntityPickerField<int>(
        selectionMode: AppEntitySelectionMode.multi,
        label: selectedPriceListIds.isEmpty
            ? ProductPricingKeys.allListsView.tr(context: context)
            : ProductPricingKeys.priceList.tr(context: context),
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
