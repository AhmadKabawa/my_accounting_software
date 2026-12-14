import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/state_management/list_selection_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_bulk_action_bar/bulk_action_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';

class BarcodeBulkActionBar extends StatelessWidget {
  const BarcodeBulkActionBar({
    super.key,
    required this.section,
    required this.controller,
    required this.selectedKeys,
    required this.selectedIds,
    required this.visibleVariants,
  });

  final ProductBarcodesSection section;
  final SalesUnitsViewController controller;
  final Set<String> selectedKeys;
  final Set<int> selectedIds;
  final List<ProductBarcodeVariant> visibleVariants;

  List<ProductBarcodeVariant> get selectableVariants => visibleVariants
      .where((variant) => variant.isActive)
      .toList(growable: false);

  @override
  Widget build(BuildContext context) => BulkActionBar(
    selectedCount: selectedIds.length,
    hiddenSelectedCount: selectedKeys.difference(
      visibleVariants.map((variant) => 'id:${variant.id}').toSet(),
    ).length,
    onClear: () => controller.setSelectedRowKeys(const {}),
    pageSelectionState: selectableVariants.isNotEmpty && selectableVariants
            .every((variant) => selectedIds.contains(variant.id))
        ? PageSelectionState.all
        : selectableVariants.any((variant) => selectedIds.contains(variant.id))
            ? PageSelectionState.partial
            : PageSelectionState.none,
    onSelectPage: (select) {
      final next = Set<String>.from(selectedKeys);
      final visible = selectableVariants
          .map((variant) => 'id:${variant.id}')
          .toSet();
      select ? next.addAll(visible) : next.removeAll(visible);
      controller.setSelectedRowKeys(next);
    },
    actions: [
      BulkAction(
        labelKey: SalesUnitsKeys.bulkGenerateInternal,
        icon: AppIcons.scan,
        permission: const Permission('catalog.manage'),
        confirm: (dialogContext, count) => showConfirmDialog(
          dialogContext,
          titleKey: SalesUnitsKeys.confirmBulkBarcodeTitle,
          messageKey: SalesUnitsKeys.confirmBulkBarcodeMessage,
          messageArgs: {'count': count.toString()},
          severity: ConfirmDialogSeverity.warning,
          impactKeys: [SalesUnitsKeys.confirmBulkBarcodeImpact],
        ),
        onRun: () async {
          for (final id in selectedIds) {
            if (!section.hasActivePrimary(id)) {
              section.useInternalAsPrimary(id);
            }
          }
        },
      ),
    ],
  );
}
