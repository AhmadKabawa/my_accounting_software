import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_split_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/product_details_sales_tabs_mapper.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_cubit.dart';

class ProductSalesUnitsVariantSplitButton extends StatelessWidget {
  const ProductSalesUnitsVariantSplitButton({
    super.key,
    required this.scope,
    required this.variants,
  });

  final ProductDetailsScope scope;
  final VariantsSectionCubit? variants;

  bool get _canManageCatalog => scope.canManage && !scope.readOnly;

  void _openTab(SalesUnitsTab tab) {
    scope.navigateTo(ProductDetailsSalesTabsMapper.locationForTab(tab));
  }

  void _addVariant() {
    if (!_canManageCatalog) return;
    final added = variants?.addSelectedVariant() ?? false;
    if (added) _openTab(SalesUnitsTab.variants);
  }

  Future<void> _generateInternalForSelected(BuildContext context) async {
    if (!_canManageCatalog) return;
    final controller = scope.salesUnitsViewController;
    if (controller == null) return;
    final selectedIds = controller.state.selectedRowKeys
        .where((key) => key.startsWith('id:'))
        .map((key) => int.tryParse(key.substring(3)))
        .whereType<int>()
        .toSet();
    if (selectedIds.isEmpty) return;
    final manager = scope.barcodeManager;
    if (manager == null) return;
    if (!manager.isDirty) await manager.load();
    if (!context.mounted) return;
    final targets = selectedIds
        .where((id) => !manager.hasActivePrimary(id))
        .toSet();
    if (targets.isEmpty) return;
    final confirmed = await showConfirmDialog(
      context,
      titleKey: SalesUnitsKeys.confirmBulkBarcodeTitle,
      messageKey: SalesUnitsKeys.confirmBulkBarcodeMessage,
      messageArgs: {'count': targets.length.toString()},
      severity: ConfirmDialogSeverity.warning,
      impactKeys: [SalesUnitsKeys.confirmBulkBarcodeImpact],
    );
    if (!confirmed || !context.mounted) return;
    for (final id in targets) {
      manager.useInternalAsPrimary(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canViewPricing =
        _canManageCatalog ||
        sl<AccessCubit>().can(const Permission('pricing.manage')) ||
        sl<AccessCubit>().can(const Permission('costs.view'));
    final canManageCosts = !scope.readOnly && sl<AccessCubit>().can(
      const Permission('costs.manage'),
    );
    final entries = <AppMenuEntry>[
      if (_canManageCatalog)
        AppMenuEntry(
          label: SalesUnitsKeys.addNewVariant,
          icon: AppIcons.add,
          onSelected: _addVariant,
          enabled: variants != null,
        ),
      if (canViewPricing)
        AppMenuEntry(
          label: SalesUnitsKeys.tabPrice,
          icon: AppIcons.sale,
          onSelected: () => _openTab(SalesUnitsTab.price),
        ),
      if (_canManageCatalog)
        AppMenuEntry(
          label: SalesUnitsKeys.scanFactoryBarcode,
          icon: AppIcons.scan,
          onSelected: () => _openTab(SalesUnitsTab.barcode),
        ),
      if (_canManageCatalog)
        AppMenuEntry(
          label: SalesUnitsKeys.generateInternalBarcode,
          icon: AppIcons.check,
          onSelected: () {},
          onSelectedAsync: () => _generateInternalForSelected(context),
          enabled: scope.salesUnitsViewController?.state.selectedRowKeys
                  .any((key) => key.startsWith('id:')) ??
              false,
        ),
      if (canManageCosts)
        AppMenuEntry(
          label: SalesUnitsKeys.addMarketCost,
          icon: AppIcons.cash,
          onSelected: () => _openTab(SalesUnitsTab.price),
        ),
    ];
    return AppSplitButton(
      labelKey: SalesUnitsKeys.addNewVariant,
      icon: AppIcons.add,
      onPressed: !_canManageCatalog || variants == null ? null : _addVariant,
      entries: entries,
      menuTooltipKey: SalesUnitsKeys.addMenuTooltip,
    );
  }
}
