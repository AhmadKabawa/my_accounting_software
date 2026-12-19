import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart';

/// Only changed rows are sent during an edit. IDs from a different invoice,
/// duplicate IDs and attempts to edit posted documents are rejected.
class PurchaseInvoiceLineChanges {
  PurchaseInvoiceLineChanges._({
    required this.added,
    required this.updated,
    required this.removedIds,
  });

  final List<PurchaseInvoiceLineDraft> added;
  final List<PurchaseInvoiceLineDraft> updated;
  final List<int> removedIds;

  factory PurchaseInvoiceLineChanges.between(
    PurchaseInvoice current,
    PurchaseInvoiceDraft draft,
  ) {
    if (!current.isDraft) {
      throw StateError('Only draft invoices may be edited');
    }
    draft.validate();
    final original = {for (final item in current.items) item.id: item};
    final retained = <int>{};
    final added = <PurchaseInvoiceLineDraft>[];
    final updated = <PurchaseInvoiceLineDraft>[];

    for (final line in draft.lines) {
      final id = line.id;
      if (id == null) {
        added.add(line);
      } else {
        final previous = original[id];
        if (previous == null || !retained.add(id)) {
          throw ArgumentError('Existing line does not belong to this draft');
        }
        if (!_sameFields(previous, line)) {
          updated.add(line);
        }
      }
    }

    return PurchaseInvoiceLineChanges._(
      added: List.unmodifiable(added),
      updated: List.unmodifiable(updated),
      removedIds: List.unmodifiable(
        original.keys.where((id) => !retained.contains(id)),
      ),
    );
  }

  static bool _sameFields(
    PurchaseInvoiceItem previous,
    PurchaseInvoiceLineDraft next,
  ) =>
      previous.variantId == next.variantId &&
      previous.warehouseId == next.warehouseId &&
      previous.quantity == next.quantity &&
      previous.unitCost == next.unitCost &&
      previous.discount == next.discount &&
      previous.tax == next.tax &&
      previous.taxRateId == next.taxRateId &&
      _trim(previous.notes) == _trim(next.notes);

  static String _trim(String? value) => value?.trim() ?? '';
}
