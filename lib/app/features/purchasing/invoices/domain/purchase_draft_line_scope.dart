import 'purchase_invoice.dart';
import 'purchase_invoice_draft.dart';

/// One product in one receiving warehouse. The save RPC replaces all lines,
/// so the other scopes must be sent back with their original identities.
final class PurchaseDraftLineScope {
  const PurchaseDraftLineScope(this.productId, this.warehouseId);

  final int productId;
  final int warehouseId;

  bool contains(PurchaseInvoiceItem item) =>
      item.productId == productId && item.warehouseId == warehouseId;

  List<PurchaseInvoiceLineDraft> existing(
    PurchaseInvoice invoice, {
    Set<int>? editableVariantIds,
  }) => [
    for (final item in invoice.items)
      if (contains(item) &&
          (editableVariantIds?.contains(item.variantId) ?? true))
        _asDraft(item),
  ];

  PurchaseInvoiceDraft replace(
    PurchaseInvoice invoice,
    List<PurchaseInvoiceLineDraft> replacement, {
    Set<int>? editableVariantIds,
  }) {
    final existingById = {
      for (final line in existing(
        invoice,
        editableVariantIds: editableVariantIds,
      ))
        line.id: line.variantId,
    };
    if (!invoice.isDraft ||
        replacement.any(
          (line) =>
              line.warehouseId != warehouseId ||
              !(editableVariantIds?.contains(line.variantId) ?? true) ||
              (line.id != null && existingById[line.id] != line.variantId),
        )) {
      throw ArgumentError('Invalid draft line replacement');
    }
    return PurchaseInvoiceDraft(
      supplierId: invoice.supplierId,
      branchId: invoice.branchId,
      currencyId: invoice.currencyId,
      exchangeRate: invoice.exchangeRate,
      invoiceDate: invoice.invoiceDate,
      dueDate: invoice.dueDate,
      invoiceNumber: invoice.invoiceNumber,
      invoiceDiscount: invoice.discount,
      notes: invoice.notes,
      lines: List.unmodifiable([
        for (final item in invoice.items)
          if (!contains(item) ||
              !(editableVariantIds?.contains(item.variantId) ?? true))
            _asDraft(item),
        ...replacement,
      ]),
    )..validate();
  }

  PurchaseInvoiceLineDraft _asDraft(PurchaseInvoiceItem item) {
    final cost = item.unitCost;
    if (cost == null) throw ArgumentError('Saved unit cost is unavailable');
    return PurchaseInvoiceLineDraft(
      id: item.id,
      variantId: item.variantId,
      warehouseId: item.warehouseId,
      quantity: item.quantity,
      unitCost: cost,
      discount: item.discount,
      tax: item.tax,
      taxRateId: item.taxRateId,
      notes: item.notes,
    );
  }
}
