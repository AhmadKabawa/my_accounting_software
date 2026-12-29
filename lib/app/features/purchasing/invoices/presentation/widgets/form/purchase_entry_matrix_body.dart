part of 'purchase_entry_dialog.dart';

Widget _entryMatrixBody(
  _PurchaseEntryDialogState state,
  PurchaseVariantMatrix matrix,
) {
  final widget = state.widget;
  final context = state.context;
  final identity = AppText.raw(
    widget.productName,
    type: AppTextType.titleMedium,
  );
  Widget warehouse({
    required String label,
    required int? selected,
    required ValueChanged<int?> onChanged,
  }) => CoreEntityPickerField<int>(
    label: label,
    enabled: widget.canScan(),
    selected: [?selected],
    options: [
      for (final warehouse in widget.warehouses)
        AppEntityOption(value: warehouse.id, label: warehouse.name),
    ],
    onChanged: (ids) => onChanged(ids.firstOrNull),
  );

  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.md,
    children: [
      if (sl.isRegistered<ProductLineDocumentAdapter>())
        sl<ProductLineDocumentAdapter>().invoiceLine(
          identity: identity,
          expanded: state._expanded,
          onToggle: state._toggleDetails,
          detailsLabel: PurchaseEntryKeys.variantDetails,
        )
      else ...[
        identity,
        AppButton(
          PurchaseEntryKeys.variantDetails,
          onPressed: state._toggleDetails,
        ),
      ],
      PurchaseBarcodeInput(
        access: widget.access,
        references: widget.references,
        canScan: widget.canScan,
        onPendingChanged: state._setScanning,
        onVariant: (variant) {
          if (!state._variants.any((item) => item.id == variant.id)) {
            return PurchasingInvoiceKeys.scanOutsideMatrix;
          }
          return matrix.incrementScannedVariant(variant.id)
              ? null
              : PurchasingInvoiceKeys.invalidQuantity;
        },
      ),
      warehouse(
        label: PurchaseEntryKeys.receivingWarehouse.tr(context: context),
        selected: state._warehouse,
        onChanged: state._changeDefaultWarehouse,
      ),
      PurchaseMatrixFields(
        matrix: matrix,
        quantity: state._quantity,
        cost: state._cost,
        currencyCode: widget.form.currency!.code,
        enabled: widget.canScan(),
        showDetails: state._expanded,
        onValidation: state._validate,
      ),
      if (state._expanded &&
          widget.warehouses.length > 1 &&
          state._variants.length > 1)
        for (final variant in state._variants)
          warehouse(
            label: _PurchaseEntryDialogState._label(variant),
            selected:
                state._warehousesByVariant[variant.id] ?? state._warehouse,
            onChanged: (id) => state._changeVariantWarehouse(variant.id, id),
          ),
    ],
  );
}
