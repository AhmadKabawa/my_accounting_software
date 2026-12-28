import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

import 'purchase_return.dart';

class ReturnDraft extends Equatable {
  const ReturnDraft({
    required this.date,
    required this.requestId,
    this.warehouse,
    this.reason = '',
    this.notes = '',
    this.settlement = ReturnSettlement.supplierCredit,
    this.quantities = const {},
  });
  final DateTime date;
  final String requestId;
  final int? warehouse;
  final String reason, notes;
  final ReturnSettlement settlement;
  final Map<int, String> quantities;

  ReturnDraft change({
    int? warehouse,
    bool clearWarehouse = false,
    String? reason,
    String? notes,
    ReturnSettlement? settlement,
    Map<int, String>? quantities,
  }) => ReturnDraft(
    date: date,
    requestId: requestId,
    warehouse: clearWarehouse ? null : warehouse ?? this.warehouse,
    reason: reason ?? this.reason,
    notes: notes ?? this.notes,
    settlement: settlement ?? this.settlement,
    quantities: quantities ?? this.quantities,
  );

  Map<int, Decimal>? get parsed {
    final values = <int, Decimal>{};
    for (final entry in quantities.entries) {
      if (entry.value.trim().isEmpty) continue;
      final amount = Decimal.tryParse(entry.value.trim());
      if (amount == null ||
          amount < Decimal.zero ||
          amount != amount.round(scale: 4))
        return null;
      if (amount > Decimal.zero) values[entry.key] = amount;
    }
    return values;
  }

  bool validFor(ReturnInvoice invoice) {
    final values = parsed;
    if (values == null ||
        values.isEmpty ||
        warehouse == null ||
        reason.trim().isEmpty ||
        reason.trim().length > 250)
      return false;
    final limits = {for (final line in invoice.lines) line.id: line.available};
    return values.entries.every(
      (e) => e.value <= (limits[e.key] ?? Decimal.zero),
    );
  }

  Map<int, Decimal> allAvailable(ReturnInvoice invoice, {int? variant}) {
    final result = <int, Decimal>{};
    for (final line in invoice.lines) {
      if (line.available > Decimal.zero &&
          (variant == null || variant == line.variantId)) {
        result[line.id] = line.available;
      }
    }
    return result;
  }

  static String newRequestId() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  @override
  List<Object?> get props => [
    date,
    warehouse,
    reason.trim(),
    notes.trim(),
    settlement,
    parsed ?? quantities,
  ];
}
