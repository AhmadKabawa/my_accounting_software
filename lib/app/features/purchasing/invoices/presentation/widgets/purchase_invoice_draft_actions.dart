import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import '../../domain/purchase_draft_line_scope.dart';
import '../../domain/purchase_invoice.dart';
import '../../domain/purchase_invoice_access.dart';
import '../../domain/purchase_invoice_reference_repository.dart';
import '../cubit/purchase_invoice_editor_cubit.dart';
import '../cubit/purchase_invoice_editor_state.dart';
import '../localization/purchasing_invoice_keys.dart';
import '../matrix/purchase_draft_lines_dialog.dart';

typedef PurchaseDraftActions =
    Widget Function(int productId, List<PurchaseInvoiceItem> items);

PurchaseDraftActions? purchaseInvoiceDraftActions(
  BuildContext context, {
  required PurchaseInvoice invoice,
  required AccessSnapshot access,
  required PurchaseInvoiceEditorReady state,
  required PurchaseInvoiceEditorCubit editor,
}) {
  if (!AppConfig.productRollups ||
      !sl.isRegistered<ProductLineDocumentAdapter>() ||
      !sl.isRegistered<PurchaseInvoiceReferenceRepository>() ||
      !invoice.isDraft ||
      state.readOnly ||
      state.requiresReview ||
      invoice.currency == null ||
      !PurchaseInvoiceAccess.can(
        access,
        PurchaseInvoiceAccess.costsPermission,
      )) {
    return null;
  }
  final allowed = PurchaseInvoiceAccess.receivingWarehouseIds(access);
  if (invoice.items.any(
        (item) => item.unitCost == null || !allowed.contains(item.warehouseId),
      ) ||
      !invoice.items.any((item) => (item.productId ?? 0) > 0)) {
    return null;
  }
  final warehouseNames = {
    for (final warehouse in access.warehouses) warehouse.id: warehouse.name,
  };
  return (productId, items) => Wrap(
    spacing: context.ui.spacing.sm,
    runSpacing: context.ui.spacing.xs,
    children: [
      for (final warehouseId in items.map((item) => item.warehouseId).toSet())
        AppButton.raw(
          PurchasingInvoiceKeys.editWarehouseLines.tr(
            context: context,
            namedArgs: {
              'warehouse': warehouseNames[warehouseId] ?? '$warehouseId',
            },
          ),
          onPressed: state.isBusy
              ? null
              : () => showAppFormDialog<bool>(
                  context,
                  (_) => PurchaseDraftLinesDialog(
                    invoice: invoice,
                    scope: PurchaseDraftLineScope(productId, warehouseId),
                    references: sl<PurchaseInvoiceReferenceRepository>(),
                    editor: editor,
                    access: context.read<AccessCubit>(),
                    snapshot: access,
                  ),
                ),
        ),
    ],
  );
}
