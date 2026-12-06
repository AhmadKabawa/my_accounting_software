import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

/// Maps simple lookup kinds to the shared Core quick-create dialog.
class QuickAddCoordinator {
  const QuickAddCoordinator({
    required this.canManage,
    required this.launcher,
    required this.refreshAfterReturn,
  });

  final bool canManage;
  final QuickCreateLauncher? launcher;
  final Future<void> Function() refreshAfterReturn;

  Future<int?> add(CatalogLookupKind kind) async {
    if (!canManage) return null;
    final quickKind = _quickCreateKind(kind);
    final currentLauncher = launcher;
    if (quickKind == null || currentLauncher == null) return null;
    final id = await currentLauncher.launch(quickKind);
    if (id != null) await refreshAfterReturn();
    return id;
  }

  QuickCreateKind? _quickCreateKind(CatalogLookupKind kind) => switch (kind) {
    CatalogLookupKind.productTypes => QuickCreateKind.productType,
    CatalogLookupKind.brands => QuickCreateKind.brand,
    CatalogLookupKind.categories => QuickCreateKind.category,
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
