import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class QuickAddCoordinator {
  const QuickAddCoordinator({
    required this.canManage,
    required this.launcher,
    required this.refreshAfterReturn,
  });

  final bool canManage;
  final QuickCreateLauncher? launcher;
  final Future<void> Function() refreshAfterReturn;

  Future<int?> add(CatalogLookupKind kind, {String? initialName}) async {
    if (!canManage) return null;
    final quickKind = quickCreateKindFor(kind);
    if (quickKind == null) return null;
    final currentLauncher = launcher;
    if (currentLauncher == null) return null;
    final id = await currentLauncher.launch(
      quickKind,
      initialName: initialName,
    );
    if (id != null) await refreshAfterReturn();
    return id;
  }

  static QuickCreateKind? quickCreateKindFor(CatalogLookupKind kind) =>
      switch (kind) {
        CatalogLookupKind.products => null,
        CatalogLookupKind.productTypes => QuickCreateKind.productType,
        CatalogLookupKind.brands => QuickCreateKind.brand,
        CatalogLookupKind.categories => QuickCreateKind.category,
        CatalogLookupKind.sizeGroups || CatalogLookupKind.sizes => null,
        CatalogLookupKind.colors => QuickCreateKind.color,
        CatalogLookupKind.countries => QuickCreateKind.country,
        CatalogLookupKind.genders => QuickCreateKind.gender,
        CatalogLookupKind.units => QuickCreateKind.unit,
        CatalogLookupKind.ageGroups => QuickCreateKind.ageGroup,
        CatalogLookupKind.seasons => QuickCreateKind.season,
        CatalogLookupKind.collections => QuickCreateKind.collection,
        CatalogLookupKind.sports => QuickCreateKind.sport,
        CatalogLookupKind.tags => QuickCreateKind.tag,
        CatalogLookupKind.materials => QuickCreateKind.material,
        CatalogLookupKind.fabricTypes => QuickCreateKind.fabricType,
        CatalogLookupKind.careInstructions => QuickCreateKind.careInstruction,
      };
}
