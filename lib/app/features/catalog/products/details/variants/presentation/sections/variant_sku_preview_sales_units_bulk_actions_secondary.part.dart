part of 'variant_sku_preview.dart';

extension _VariantsContentSalesUnitsBulkActionsSecondary on _VariantsContentState {
  List<BulkAction> _buildVariantBulkActionsSecondary({
    required BuildContext context,
    required VariantsSectionState state,
    required Set<String> selectedKeys,
    required Set<String?> selectedColorKeys,
    required void Function(SalesUnitsBulkOperationResult) showBulkResult,
  }) {
    return [
BulkAction(
                labelKey: SalesUnitsKeys.bulkRegenerateIdentifiers,
                icon: AppIcons.star,
                permission: const Permission('catalog.manage'),
                confirm: (dialogContext, count) => showConfirmDialog(
                  dialogContext,
                  titleKey: SalesUnitsKeys.confirmBulkRegenerateIdentifiersTitle,
                  messageKey: SalesUnitsKeys.confirmBulkRegenerateIdentifiersMessage,
                  messageArgs: {'count': count.toString()},
                  severity: ConfirmDialogSeverity.warning,
                  impactKeys: [SalesUnitsKeys.confirmBulkRegenerateIdentifiersImpact],
                ),
                onRun: () async {
                  showBulkResult(
                    widget.cubit.regenerateAutomaticIdentifiers(selectedKeys),
                  );
                },
              ),
              BulkAction(
                labelKey: SalesUnitsKeys.bulkActivate,
                icon: AppIcons.restore,
                permission: const Permission('catalog.manage'),
                onRun: () async {
                  showBulkResult(widget.cubit.setActiveRows(selectedKeys, true));
                },
              ),
              BulkAction(
                labelKey: SalesUnitsKeys.bulkDeactivate,
                icon: AppIcons.block,
                permission: const Permission('catalog.manage'),
                confirm: (dialogContext, count) => showConfirmDialog(
                  dialogContext,
                  titleKey: SalesUnitsKeys.confirmBulkDeactivateTitle,
                  messageKey: SalesUnitsKeys.confirmBulkDeactivateMessage,
                  messageArgs: {'count': count.toString()},
                  severity: ConfirmDialogSeverity.warning,
                  impactKeys: [SalesUnitsKeys.confirmBulkDeactivateImpact],
                ),
                onRun: () async {
                  showBulkResult(widget.cubit.setActiveRows(selectedKeys, false));
                },
              )
    ];
  }
}
