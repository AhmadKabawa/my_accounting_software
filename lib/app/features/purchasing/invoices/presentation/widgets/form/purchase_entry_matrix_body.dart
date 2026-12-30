part of 'purchase_entry_dialog.dart';

Widget _entryMatrixBody(
  _PurchaseEntryDialogState state,
  PurchaseVariantMatrix matrix,
  VoidCallback clearFailure,
) {
  final widget = state.widget;
  final context = state.context;
  final currency = widget.form.currency!;
  Widget warehouse({
    Key? key,
    required String label,
    required int? selected,
    required ValueChanged<int?> onChanged,
  }) => CoreEntityPickerField<int>(
    key: key,
    label: label,
    enabled: widget.canScan(),
    selected: [?selected],
    options: [
      for (final warehouse in widget.warehouses)
        AppEntityOption(value: warehouse.id, label: warehouse.name),
    ],
    onChanged: (ids) {
      onChanged(ids.firstOrNull);
      clearFailure();
    },
  );

  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.md,
    children: [
      Semantics(
        header: true,
        child: AppText.raw(widget.productName, type: AppTextType.titleLarge),
      ),
      if (state._variants.length == 1)
        AppText.raw(state._variants.single.sku, type: AppTextType.bodySmall),
      PurchaseMatrixFields(
        matrix: matrix,
        quantity: state._quantity,
        cost: state._cost,
        currencyCode: currency.code,
        enabled: widget.canScan(),
        showDetails: state._expanded,
        showFilledSummary: false,
        validation: state._error,
        onValidation: (error) {
          state._validate(error);
          clearFailure();
        },
        detailsAction: Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            state._expanded
                ? PurchaseEntryKeys.hideVariantDetails
                : PurchaseEntryKeys.variantDetails,
            variant: AppButtonVariant.outlined,
            onPressed: state._toggleDetails,
          ),
        ),
        entryContext: AppCard(
          child: FormSection(
            title: PurchaseEntryKeys.receivingSection,
            children: [
              warehouse(
                key: const ValueKey('purchase.receiving.default'),
                label: PurchaseEntryKeys.receivingWarehouse.tr(
                  context: context,
                ),
                selected: state._warehouse,
                onChanged: state._changeDefaultWarehouse,
              ),
              PurchaseBarcodeInput(
                access: widget.access,
                references: widget.references,
                canScan: widget.canScan,
                onPendingChanged: state._setScanning,
                onVariant: (variant) {
                  if (!state._variants.any((item) => item.id == variant.id)) {
                    return PurchasingInvoiceKeys.scanOutsideMatrix;
                  }
                  if (!matrix.incrementScannedVariant(variant.id)) {
                    return PurchasingInvoiceKeys.invalidQuantity;
                  }
                  clearFailure();
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      if (state._expanded &&
          widget.warehouses.length > 1 &&
          state._variants.length > 1)
        AppCard(
          child: FormSection(
            title: PurchaseEntryKeys.variantWarehouses,
            description: PurchaseEntryKeys.variantWarehousesHint,
            children: [
              for (final variant in state._variants)
                warehouse(
                  key: ValueKey('purchase.receiving.${variant.id}'),
                  label: [
                    _PurchaseEntryDialogState._label(variant),
                    if (_PurchaseEntryDialogState._label(variant) !=
                        variant.sku)
                      variant.sku,
                  ].join(' · '),
                  selected:
                      state._warehousesByVariant[variant.id] ??
                      state._warehouse,
                  onChanged: (id) =>
                      state._changeVariantWarehouse(variant.id, id),
                ),
            ],
          ),
        ),
    ],
  );
}
