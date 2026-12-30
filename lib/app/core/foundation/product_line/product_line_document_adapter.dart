import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';
import '../money/money.dart';
import '../../localization/translations/app_key.dart';

/// Document callers supply only already-authorized facts. The catalog owns
/// presentation; document persistence and permission checks stay with the caller.
abstract interface class ProductLineDocumentAdapter {
  /// Renders already-formatted values from one authorized document. Labels
  /// are supplied by callers so cost, price and refund keep their meanings.
  Widget invoiceLine({
    required Widget identity,
    List<({AppKey label, Widget value})> fields = const [],
    bool expanded = false,
    VoidCallback? onToggle,
    AppKey? detailsLabel,
  });

  /// Count documents own unit-separated numbers and pass the summary as
  /// identity content; the catalog owns the shared expandable chrome.
  Widget stockCountLine({
    required Widget identity,
    required bool expanded,
    required VoidCallback onToggle,
  });

  Widget purchaseLine({
    required int productId,
    required Widget identity,
    required List<({Decimal quantity, Money? unitCost})> lines,
    required bool showCosts,
    required bool expanded,
    required VoidCallback onToggle,
  });
}
