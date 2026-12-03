import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

typedef QuickAddRoute = Future<void> Function(CatalogLookupKind kind);

/// Coordinates only the QuickCreate kinds already supported by Core.
/// The owner supplies the CAT-07 route fallback and refreshes after return.
class QuickAddCoordinator {
  const QuickAddCoordinator({
    required this.canManage,
    required this.launcher,
    required this.openOwnerRoute,\n    required this.refreshAfterReturn,
  });

  final bool canManage;
  final QuickCreateLauncher? launcher;
  final QuickAddRoute openOwnerRoute;\n  final Future<void> Function() refreshAfterReturn;

  Future<int?> add(CatalogLookupKind kind) async {
    if (!canManage) return null;
    final quickKind = _quickCreateKind(kind);
    if (quickKind == null) return null;
    final currentLauncher = launcher;
    if (currentLauncher != null) return currentLauncher.launch(quickKind);
    await openOwnerRoute(kind);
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
