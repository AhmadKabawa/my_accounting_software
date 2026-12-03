import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/quick_add_coordinator.dart';

void main() {
  test('maps only existing QuickCreate kinds', () async {\n    final launched = <QuickCreateKind>[];\n    final coordinator = QuickAddCoordinator(\n      canManage: true,\n      launcher: _Launcher((kind) async {\n        launched.add(kind);\n        return 1;\n      }),\n      openOwnerRoute: (_) async {},\n      refreshAfterReturn: () async {},\n    );\n\n    for (final kind in CatalogLookupKind.values) {\n      await coordinator.add(kind);\n    }\n\n    expect(launched, [\n      QuickCreateKind.productType,\n      QuickCreateKind.brand,\n      QuickCreateKind.country,\n      QuickCreateKind.category,\n      QuickCreateKind.gender,\n      QuickCreateKind.color,\n    ]);\n  });\n\n  test('does not expose quick add without catalog.manage', () async {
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

  test('uses the existing Core launcher and refreshes after creation', () async {
    var refreshed = false;
    final coordinator = QuickAddCoordinator(
      canManage: true,
      launcher: _Launcher((_) async => 12),
      openOwnerRoute: (_) async {},
      refreshAfterReturn: () async { refreshed = true; },
    );

    expect(await coordinator.add(CatalogLookupKind.brands), 12);
    expect(refreshed, isTrue);
  });

  test('routes to the owning feature and refreshes when no adapter exists', () async {
    CatalogLookupKind? opened;
    var refreshed = false;
    final coordinator = QuickAddCoordinator(
      canManage: true,
      launcher: null,
      openOwnerRoute: (kind) async { opened = kind; },
      refreshAfterReturn: () async => refreshed = true,
    );

    expect(await coordinator.add(CatalogLookupKind.categories), isNull);
    expect(opened, CatalogLookupKind.categories);
    expect(refreshed, isTrue);
  });

  test('does not invent QuickCreate kinds for derived lookups', () async {
    var opened = false;
    final coordinator = QuickAddCoordinator(
      canManage: true,
      launcher: null,
      openOwnerRoute: (_) async { opened = true; },
      refreshAfterReturn: () async {},
    );

    expect(await coordinator.add(CatalogLookupKind.seasons), isNull);
    expect(opened, isFalse);
  });
}

class _Launcher implements QuickCreateLauncher {
  _Launcher(this.onLaunch);
  final Future<int?> Function() onLaunch;

  @override
  Future<int?> launch(QuickCreateKind kind) => onLaunch();
}
