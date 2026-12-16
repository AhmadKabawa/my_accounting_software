import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/state_management/list_selection_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_bulk_action_bar/bulk_action_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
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
    selectedCount: selectedKeys.length,
    hiddenSelectedCount: selectedKeys.difference(
      visibleVariants.map((variant) => 'id:${variant.id}').toSet(),
    ).length,
    onClear: controller.clearSelection,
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
        labelKey: ProductBarcodesKeys.bulkDeactivateBarcodes,
        icon: AppIcons.block,
        permission: const Permission('catalog.manage'),
        confirm: (dialogContext, count) => showConfirmDialog(
          dialogContext,
          titleKey: ProductBarcodesKeys.confirmBulkDeactivateBarcodesTitle,
          messageKey: ProductBarcodesKeys.confirmBulkDeactivateBarcodesMessage,
          messageArgs: {'count': count.toString()},
          severity: ConfirmDialogSeverity.warning,
          impactKeys: [ProductBarcodesKeys.confirmBulkDeactivateBarcodesImpact],
        ),
        onRun: () async {
          var executed = 0;
          var skipped = selectedKeys.length - selectedIds.length;
          final processedVariantIds = <int>{};
          for (final entry in List<ProductBarcodeEntry>.of(section.entries)) {
            if (!selectedIds.contains(entry.variantId) || !entry.isActive) continue;
            processedVariantIds.add(entry.variantId);
            if (section.deactivate(entry.id, entry.tempId)) {
              executed++;
            } else {
              skipped++;
            }
          }
          // A selected saved variant without an active barcode is not a
          // successful no-op: report it as skipped so the summary is honest.
          skipped += selectedIds.difference(processedVariantIds).length;
          final reasons = [
            if (selectedKeys.length > selectedIds.length)
              '${selectedKeys.length - selectedIds.length} ${SalesUnitsKeys.bulkSkipDraftRequiresSave.tr(context: context)}',
            if (skipped > selectedKeys.length - selectedIds.length)
              '${skipped - (selectedKeys.length - selectedIds.length)} ${SalesUnitsKeys.bulkSkipOperationFailed.tr(context: context)}',
          ].join('، ');
          MessageViewWidgets.showMessage(
            context,
            messageKey: SalesUnitsKeys.bulkOperationSummary,
            messageArgs: {
              'executed': executed.toString(),
              'skipped': skipped.toString(),
              'reasons': reasons.isEmpty
                  ? SalesUnitsKeys.noSkipReasons.tr(context: context)
                  : reasons,
            },
            type: skipped > 0 ? MessageType.warning : MessageType.success,
          );
        },
      ),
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
          var executed = 0;
          var skipped = selectedKeys.length - selectedIds.length;
          var skippedForPrimary = 0;
          var skippedForFailure = 0;
          for (final id in selectedIds) {
            if (section.hasActivePrimary(id)) {
              skipped++;
              skippedForPrimary++;
            } else if (section.useInternalAsPrimary(id)) {
              executed++;
            } else {
              skipped++;
              skippedForFailure++;
            }
          }
          final reasons = [
            if (selectedKeys.length > selectedIds.length)
              '${selectedKeys.length - selectedIds.length} ${SalesUnitsKeys.bulkSkipDraftRequiresSave.tr(context: context)}',
            if (skippedForPrimary > 0)
              '$skippedForPrimary ${SalesUnitsKeys.bulkSkipHasPrimary.tr(context: context)}',
            if (skippedForFailure > 0)
              '$skippedForFailure ${SalesUnitsKeys.bulkSkipOperationFailed.tr(context: context)}',
          ].join('، ');
          MessageViewWidgets.showMessage(
            context,
            messageKey: SalesUnitsKeys.bulkOperationSummary,
            messageArgs: {
              'executed': executed.toString(),
              'skipped': skipped.toString(),
              'reasons': reasons.isEmpty
                  ? SalesUnitsKeys.noSkipReasons.tr(context: context)
                  : reasons,
            },
            type: skipped > 0 ? MessageType.warning : MessageType.success,
          );
        },
      ),
    ],
  );
}
