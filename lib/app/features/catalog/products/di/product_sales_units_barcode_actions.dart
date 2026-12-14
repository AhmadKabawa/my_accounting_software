import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';

Future<int?> requestSalesUnitsInternalBarcodes(
  BuildContext context,
  ProductDetailsScope scope,
) async {
  if (scope.readOnly || !scope.canManage) return null;
  final manager = scope.barcodeManager;
  if (manager == null) return null;
  await manager.load();
  if (!context.mounted) return null;
  final missingCount = manager.missingPrimaryCount;
  if (missingCount == 0) return 0;
  final confirmed = await showConfirmDialog(
    context,
    titleKey: SalesUnitsKeys.generateInternalConfirmTitle,
    messageKey: SalesUnitsKeys.generateInternalConfirmMessage,
    messageArgs: {'count': missingCount.toString()},
    severity: ConfirmDialogSeverity.warning,
    impactKeys: [SalesUnitsKeys.draftSaveNotice],
  );
  if (!confirmed || !context.mounted) return null;
  final count = manager.requestInternalForEmptyVariants();
  scope.onDraftChanged?.call();
  return count;
}
