import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_split_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/navigation/product_details_sales_tabs_mapper.dart';

class BarcodeSalesUnitsSplitButton extends StatelessWidget {
  const BarcodeSalesUnitsSplitButton({
    super.key,
    required this.scope,
    required this.section,
    required this.readOnly,
    required this.onComplete,
    required this.onShowList,
  });

  final ProductDetailsScope scope;
  final ProductBarcodesSection section;
  final bool readOnly;
  final Future<void> Function() onComplete;
  final VoidCallback onShowList;

  int get _missingCount => section.activeVariants
      .where((variant) => !section.hasActivePrimary(variant.id))
      .length;

  void _openTab(SalesUnitsTab tab) {
    scope.navigateTo(ProductDetailsSalesTabsMapper.locationForTab(tab));
  }

  @override
  Widget build(BuildContext context) {
    final access = sl<AccessCubit>();
    final canManageCatalog = scope.canManage && !readOnly;
    final canManagePricing = access.can(const Permission('pricing.manage'));
    final canManageCosts =
        !readOnly && access.can(const Permission('costs.manage'));
    final entries = <AppMenuEntry>[
      if (canManageCatalog)
        AppMenuEntry(
          label: SalesUnitsKeys.addNewVariant,
          icon: AppIcons.add,
          onSelected: () => _openTab(SalesUnitsTab.variants),
        ),
      if (canManageCatalog || canManagePricing)
        AppMenuEntry(
          label: SalesUnitsKeys.tabPrice,
          icon: AppIcons.sale,
          onSelected: () => _openTab(SalesUnitsTab.price),
        ),
      if (canManageCatalog)
        AppMenuEntry(
          label: SalesUnitsKeys.scanFactoryBarcode,
          icon: AppIcons.scan,
          onSelected: onShowList,
        ),
      if (canManageCatalog)
        AppMenuEntry(
          label: SalesUnitsKeys.generateInternalBarcode,
          icon: AppIcons.check,
          onSelected: () {},
          onSelectedAsync: onComplete,
          enabled: _missingCount > 0,
        ),
      if (canManageCosts)
        AppMenuEntry(
          label: SalesUnitsKeys.addMarketCost,
          icon: AppIcons.cash,
          onSelected: () => _openTab(SalesUnitsTab.price),
        ),
    ];
    final label = SalesUnitsKeys.completeBarcodesCount.tr(
      context: context,
      namedArgs: {'count': _missingCount.toString()},
    );
    return AppSplitButton.raw(
      label,
      icon: AppIcons.scan,
      onPressed: canManageCatalog && _missingCount > 0
          ? () {
              onComplete();
            }
          : null,
      entries: entries,
      menuTooltipKey: SalesUnitsKeys.addMenuTooltip,
    );
  }
}
