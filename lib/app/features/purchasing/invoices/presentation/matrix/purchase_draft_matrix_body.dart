part of 'purchase_draft_lines_dialog.dart';

Widget _matrixBody(
  _PurchaseDraftLinesDialogState state,
  PurchaseVariantMatrix matrix,
) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  spacing: state.context.ui.spacing.md,
  children: [
    if (state._preservedLines > 0)
      AppText.raw(
        PurchasingInvoiceKeys.preservedDraftLines.tr(
          context: state.context,
          namedArgs: {'count': '${state._preservedLines}'},
        ),
      ),
    PurchaseBarcodeInput(
      access: state.widget.access,
      references: state.widget.references,
      canScan: () => state._canScan,
      onPendingChanged: state._scanningChanged,
      onVariant: (variant) {
        if (!state._editableVariantIds.contains(variant.id)) {
          return PurchasingInvoiceKeys.scanOutsideMatrix;
        }
        return matrix.incrementScannedVariant(variant.id)
            ? null
            : PurchasingInvoiceKeys.invalidQuantity;
      },
    ),
    PurchaseDraftQuickFill(
      matrix: matrix,
      quantity: state._quantity,
      cost: state._cost,
      enabled: !state._saving && !state._needsReload,
      onValidation: state._validationChanged,
    ),
    AppMatrixEditor(
      controller: matrix.controller,
      allowEnableDisabledCells: false,
      readOnly: state._saving || state._needsReload,
    ),
  ],
);
