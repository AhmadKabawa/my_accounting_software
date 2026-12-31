import 'dart:convert';

import '../domain/pos_models.dart';

/// Versioned payload for the existing cashier/session secure-storage key.
/// The nested basket, UUID and frozen checkout request are not rewritten.
final class PosBasketSnapshot {
  PosBasketSnapshot(
    this.tabs,
    this.activeIndex, {
    this.lastReceipt,
    this.floorOrders = const {},
  }) {
    if (tabs.isEmpty || activeIndex < 0 || activeIndex >= tabs.length) {
      throw const FormatException('Invalid POS basket snapshot');
    }
  }

  final List<PosBasket> tabs;
  final int activeIndex;
  final PosJson? lastReceipt;
  // Retain links for held drafts as well as open tabs until shift close.
  final Map<String, (String, int)> floorOrders;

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
      floorOrders: {
        for (final entry in (json['floor_orders'] as Map? ?? {}).entries)
          entry.key as String: (
            entry.value[0] as String,
            entry.value[1] as int,
          ),
      },
      lastReceipt: json['last_receipt'] as PosJson?,
    );
  }

  String encode() => jsonEncode({
    'version': 2,
    'active_index': activeIndex,
    if (lastReceipt != null) 'last_receipt': lastReceipt,
    if (floorOrders.isNotEmpty)
      'floor_orders': {
        for (final entry in floorOrders.entries)
          entry.key: [entry.value.$1, entry.value.$2],
      },
    'tabs': tabs.map((tab) => tab.toJson()).toList(),
  });
}
