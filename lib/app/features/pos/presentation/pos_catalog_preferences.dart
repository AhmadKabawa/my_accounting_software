import 'dart:convert';

import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'pos_controller.dart';

enum PosCatalogView { images, compact, list }

/// Only UI preferences; never stores inventory, prices or customer data.
final class PosCatalogPreferences {
  PosCatalogPreferences(this.controller);
  final PosController controller;
  PosCatalogView view = PosCatalogView.images;
  bool? categoriesOpen;
  bool bestSelling = false;
  final favorites = <int>{};
  final pins = <int>[];
  StorageKey get _key =>
      StorageKey('pos.catalog.v1.${controller.access.state.snapshot!.userId}');

  Future<void> load() async {
    final raw = await controller.storage.read<String>(_key);
    if (raw == null) return;
    final json = jsonDecode(raw) as Map<String, dynamic>;
    view = json['view'] == PosCatalogView.list.name
        ? PosCatalogView.list
        : PosCatalogView.images;
    categoriesOpen = json['categories_open'] as bool?;
    bestSelling = json['best_selling'] == true;
    favorites.addAll((json['favorites'] as List? ?? const []).cast<int>());
    pins.addAll((json['pins'] as List? ?? const []).cast<int>());
  }

  Future<void> _tail = Future<void>.value();
  Future<void> save() {
    final payload = jsonEncode({
      'view': view.name,
      'categories_open': categoriesOpen,
      'best_selling': bestSelling,
      'favorites': favorites.toList(),
      'pins': pins,
    });
    final next = _tail.then((_) => controller.storage.write(_key, payload));
    _tail = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }
}
