import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';
import '../money/money.dart';

/// Document callers supply only already-authorized facts. The catalog owns
/// presentation; document persistence and permission checks stay with the caller.
abstract interface class ProductLineDocumentAdapter {
  Widget purchaseLine({
    required int productId,
    required Widget identity,
    required List<({Decimal quantity, Money? unitCost})> lines,
    required bool showCosts,
    required bool expanded,
    required VoidCallback onToggle,
  });
}
