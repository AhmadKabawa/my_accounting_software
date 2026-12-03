import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

typedef QuickAddRoute = Future<void> Function(CatalogLookupKind kind);

/// Coordinates only QuickCreate kinds already supported by Core.
class QuickAddCoordinator {
  const QuickAddCoordinator({
    required this.canManage,
    required this.launcher,
    required this.openOwnerRoute,
    required this.refreshAfterReturn,
  });

  final bool canManage;
  final QuickCreateLauncher? launcher;
  final QuickAddRoute openOwnerRoute;
  final Future<void> Function() refreshAfterReturn;

  Future<int?> add(CatalogLookupKind kind) async {
    if (!canManage) return null;
    final quickKind = _quickCreateKind(kind);
    if (quickKind == null) return null;
    final currentLauncher = launcher;
    if (currentLauncher != null) {
      final id = await currentLauncher.launch(quickKind);
      if (id != null) await refreshAfterReturn();
      return id;
    }
    await openOwnerRoute(kind);
    await refreshAfterReturn();
    return null;
  }

  QuickCreateKind? _quickCreateKind(CatalogLookupKind kind) => switch (kind) {
    CatalogLookupKind.brands => QuickCreateKind.brand,
    CatalogLookupKind.categories => QuickCreateKind.category,
    CatalogLookupKind.colors => QuickCreateKind.color,
    CatalogLookupKind.countries => QuickCreateKind.country,
    CatalogLookupKind.genders => QuickCreateKind.gender,
    CatalogLookupKind.productTypes => QuickCreateKind.productType,
    _ => null,
  };
}
