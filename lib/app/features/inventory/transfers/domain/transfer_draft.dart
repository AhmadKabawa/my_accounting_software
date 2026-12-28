import 'package:decimal/decimal.dart';
import 'stock_transfer.dart';

class TransferDraft {
  TransferDraft({
    required this.uuid,
    this.id,
    this.from,
    this.to,
    this.version,
    this.notes = '',
    Iterable<TransferLine> initial = const [],
  }) {
    quantities.addEntries(initial.map((l) => MapEntry(l.variantId, l.requested)));
  }

  final String uuid;
  final int? id;
  int? from, to;
  final String? version;
  String notes;
  final Map<int, Decimal> quantities = {};

  void scan(int variantId) {
    quantities.update(
      variantId,
      (quantity) => quantity + Decimal.one,
      ifAbsent: () => Decimal.one,
    );
  }

  void setQuantity(int variantId, Decimal quantity) {
    if (quantity == Decimal.zero) {
      quantities.remove(variantId);
    } else {
      quantities[variantId] = quantity;
    }
  }

  Decimal get total => quantities.values.fold(Decimal.zero, (a, b) => a + b);

  bool get valid =>
      from != null && to != null && from != to &&
      quantities.values.every((q) => validQuantity(q) && q > Decimal.zero);

  Map<String, Object?> payload() => {
    'p_transfer_id': id,
    'p_header': {
      'uuid': uuid,
      'from_warehouse_id': from,
      'to_warehouse_id': to,
      'updated_at': version,
      'notes': notes.trim(),
    },
    'p_items': [
      for (final entry in quantities.entries)
        {'variant_id': entry.key, 'quantity_requested': entry.value.toString()},
    ],
  };
}

class Shipment {
  Shipment(List<TransferLine> lines)
    : quantities = {for (final l in lines) l.id: l.requested};
  final Map<int, Decimal> quantities;

  Decimal get total => quantities.values.fold(Decimal.zero, (a, b) => a + b);

  bool valid(List<TransferLine> lines) =>
      quantities.length == lines.length && total > Decimal.zero &&
      lines.every((l) {
        final q = quantities[l.id];
        return q != null && validQuantity(q) && q <= l.requested;
      });

  List<Map<String, Object?>> payload() => [
    for (final entry in quantities.entries)
      {'item_id': entry.key, 'quantity_shipped': entry.value.toString()},
  ];
}

class ReceiptQuantity {
  const ReceiptQuantity(this.received, this.damaged, this.missing);
  final Decimal received, damaged, missing;
  Decimal get total => received + damaged + missing;
  bool get valid =>
      [received, damaged, missing].every(validQuantity);
}

class Receipt {
  Receipt(List<TransferLine> lines)
    : quantities = {
        for (final l in lines)
          l.id: ReceiptQuantity(l.shipped, Decimal.zero, Decimal.zero),
      };
  final Map<int, ReceiptQuantity> quantities;

  Decimal get total => quantities.values.fold(Decimal.zero, (a, b) => a + b.total);
  bool get hasDamage => quantities.values.any((q) => q.damaged > Decimal.zero);

  bool valid(List<TransferLine> lines) =>
      lines.isNotEmpty && quantities.length == lines.length &&
      lines.every((l) {
        final q = quantities[l.id];
        return q != null && q.valid && q.total == l.shipped;
      });

  List<Map<String, Object?>> payload() => [
    for (final entry in quantities.entries)
      {
        'item_id': entry.key,
        'quantity_received': entry.value.received.toString(),
        'quantity_damaged': entry.value.damaged.toString(),
        'quantity_missing': entry.value.missing.toString(),
      },
  ];
}
