import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/quick_add_coordinator.dart';
import 'package:accounting_software/app/quick_create/app_quick_create_launcher.dart';

void main() {
  test('every quick-create kind has a default editor handler', () {
    for (final kind in QuickCreateKind.values) {
      expect(
        AppQuickCreateLauncher.hasDefaultHandlerFor(kind),
        isTrue,
        reason: 'Missing default editor for $kind',
      );
    }
  });

  test('every lookup kind maps to one quick-create kind', () {
    final mapped = CatalogLookupKind.values
        .map(QuickAddCoordinator.quickCreateKindFor)
        .whereType<QuickCreateKind>()
        .toSet();

    expect(mapped, QuickCreateKind.values.toSet());
    expect(
      QuickAddCoordinator.quickCreateKindFor(CatalogLookupKind.sizeGroups),
      isNull,
    );
    expect(
      QuickAddCoordinator.quickCreateKindFor(CatalogLookupKind.sizes),
      isNull,
    );
  });
}
