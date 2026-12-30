import 'dart:convert';

import '../domain/pos_models.dart';

/// Versioned payload for the existing cashier/session secure-storage key.
/// The nested basket, UUID and frozen checkout request are not rewritten.
final class PosBasketSnapshot {
  PosBasketSnapshot(this.tabs, this.activeIndex, {this.lastReceipt}) {
    if (tabs.isEmpty || activeIndex < 0 || activeIndex >= tabs.length) {
      throw const FormatException('Invalid POS basket snapshot');
    }
  }

  final List<PosBasket> tabs;
  final int activeIndex;
  final PosJson? lastReceipt;

  PosBasket get active => tabs[activeIndex];

  factory PosBasketSnapshot.decode(String raw) {
    final json = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    if (!json.containsKey('version')) {
      return PosBasketSnapshot([PosBasket.fromJson(json)], 0);
    }
    if (json['version'] != 2) {
      throw const FormatException('Unknown POS basket snapshot version');
    }
    final tabs = (json['tabs'] as List)
        .map((tab) => PosBasket.fromJson(Map<String, dynamic>.from(tab as Map)))
        .toList();
    return PosBasketSnapshot(
      tabs,
      json['active_index'] as int,
      lastReceipt: json['last_receipt'] as PosJson?,
    );
  }

  String encode() => jsonEncode({
    'version': 2,
    'active_index': activeIndex,
    if (lastReceipt != null) 'last_receipt': lastReceipt,
    'tabs': tabs.map((tab) => tab.toJson()).toList(),
  });
}
