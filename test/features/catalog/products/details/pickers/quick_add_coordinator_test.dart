import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/quick_add_coordinator.dart';

void main() {
  test('maps only existing QuickCreate kinds', () async {
    final launched = <QuickCreateKind>[];
    final coordinator = QuickAddCoordinator(
      canManage: true,
      launcher: _Launcher((kind) async {
        launched.add(kind);
        return 1;
      }),
      openOwnerRoute: (_) async {},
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
      openOwnerRoute: (_) async {},
      refreshAfterReturn: () async {},
    );

    expect(await coordinator.add(CatalogLookupKind.brands), isNull);
    expect(launched, isFalse);
  });

  test(
    'uses the existing Core launcher and refreshes after creation',
    () async {
      var refreshed = false;
      final coordinator = QuickAddCoordinator(
        canManage: true,
        launcher: _Launcher((_) async => 12),
        openOwnerRoute: (_) async {},
        refreshAfterReturn: () async {
          refreshed = true;
        },
      );

      expect(await coordinator.add(CatalogLookupKind.brands), 12);
      expect(refreshed, isTrue);
    },
  );

  test(
    'routes to the owning feature and refreshes when no adapter exists',
    () async {
      CatalogLookupKind? opened;
      var refreshed = false;
      final coordinator = QuickAddCoordinator(
        canManage: true,
        launcher: null,
        openOwnerRoute: (kind) async {
          opened = kind;
        },
        refreshAfterReturn: () async {
          refreshed = true;
        },
      );

      expect(await coordinator.add(CatalogLookupKind.categories), isNull);
      expect(opened, CatalogLookupKind.categories);
      expect(refreshed, isTrue);
    },
  );

  test('does not invent QuickCreate kinds for derived lookups', () async {
    var opened = false;
    final coordinator = QuickAddCoordinator(
      canManage: true,
      launcher: null,
      openOwnerRoute: (_) async {
        opened = true;
      },
      refreshAfterReturn: () async {},
    );

    expect(await coordinator.add(CatalogLookupKind.seasons), isNull);
    expect(opened, isFalse);
  });
}

class _Launcher implements QuickCreateLauncher {
  _Launcher(this.onLaunch);
  final Future<int?> Function(QuickCreateKind kind) onLaunch;

  @override
  Future<int?> launch(QuickCreateKind kind) => onLaunch(kind);
}
