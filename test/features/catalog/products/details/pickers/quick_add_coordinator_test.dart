import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/quick_add_coordinator.dart';

void main() {
  test('maps every simple lookup kind to the shared Core launcher', () async {
    final launched = <QuickCreateKind>[];
    final coordinator = QuickAddCoordinator(
      canManage: true,
      launcher: _Launcher((kind) async {
        launched.add(kind);
        return 1;
      }),
      refreshAfterReturn: () async {},
    );
    for (final kind in CatalogLookupKind.values) {
      await coordinator.add(kind);
    }
    expect(launched, [
      QuickCreateKind.productType,
      QuickCreateKind.brand,
      QuickCreateKind.country,
      QuickCreateKind.category,
      QuickCreateKind.gender,
      QuickCreateKind.color,
      QuickCreateKind.unit,
      QuickCreateKind.ageGroup,
      QuickCreateKind.season,
      QuickCreateKind.collection,
      QuickCreateKind.sport,
      QuickCreateKind.tag,
      QuickCreateKind.material,
      QuickCreateKind.fabricType,
      QuickCreateKind.careInstruction,
    ]);
  });

  test('does not expose quick add without catalog.manage', () async {
    var launched = false;
    final coordinator = QuickAddCoordinator(
      canManage: false,
      launcher: _Launcher((_) async {
        launched = true;
        return 12;
      }),
      refreshAfterReturn: () async {},
    );
    expect(await coordinator.add(CatalogLookupKind.brands), isNull);
    expect(launched, isFalse);
  });

  test('does not navigate away when the Core dialog is unavailable', () async {
    var refreshed = false;
    final coordinator = QuickAddCoordinator(
      canManage: true,
      launcher: null,
      refreshAfterReturn: () async => refreshed = true,
    );
    expect(await coordinator.add(CatalogLookupKind.brands), isNull);
    expect(refreshed, isFalse);
  });

  test('refreshes options after a successful Core creation', () async {
    var refreshed = false;
    final coordinator = QuickAddCoordinator(
      canManage: true,
      launcher: _Launcher((_) async => 12),
      refreshAfterReturn: () async => refreshed = true,
    );
    expect(await coordinator.add(CatalogLookupKind.brands), 12);
    expect(refreshed, isTrue);
  });
}

class _Launcher implements QuickCreateLauncher {
  _Launcher(this.onLaunch);
  final Future<int?> Function(QuickCreateKind kind) onLaunch;
  @override
  Future<int?> launch(QuickCreateKind kind) => onLaunch(kind);
}
