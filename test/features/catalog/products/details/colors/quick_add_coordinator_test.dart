import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/quick_add/product_color_quick_add_coordinator.dart';

class _FakeLauncher implements QuickCreateLauncher {
  QuickCreateKind? lastKind;
  int? result;
  int calls = 0;

  @override
  Future<int?> launch(QuickCreateKind kind) async {
    calls++;
    lastKind = kind;
    return result;
  }
}

void main() {
  test(
    'launches color quick create, refreshes, and returns the new reference ID',
    () async {
      final launcher = _FakeLauncher()..result = 42;
      var refreshed = false;
      var routeOpened = false;
      final coordinator = ProductColorQuickAddCoordinator(
        canManage: true,
        launcher: launcher,
        openOwnerRoute: () async => routeOpened = true,
        refreshAfterReturn: () async => refreshed = true,
      );

      final id = await coordinator.add();

      expect(id, 42);
      expect(launcher.lastKind, QuickCreateKind.color);
      expect(launcher.calls, 1);
      expect(refreshed, isTrue);
      expect(routeOpened, isFalse);
    },
  );

  test(
    'permission denial prevents launch, route navigation, and refresh',
    () async {
      final launcher = _FakeLauncher()..result = 42;
      var refreshed = false;
      var routeOpened = false;
      final coordinator = ProductColorQuickAddCoordinator(
        canManage: false,
        launcher: launcher,
        openOwnerRoute: () async => routeOpened = true,
        refreshAfterReturn: () async => refreshed = true,
      );

      final id = await coordinator.add();

      expect(id, isNull);
      expect(launcher.calls, 0);
      expect(refreshed, isFalse);
      expect(routeOpened, isFalse);
    },
  );

  test(
    'falls back to the owner route and refreshes when no launcher is registered',
    () async {
      var refreshed = false;
      var routeOpened = false;
      final coordinator = ProductColorQuickAddCoordinator(
        canManage: true,
        launcher: null,
        openOwnerRoute: () async => routeOpened = true,
        refreshAfterReturn: () async => refreshed = true,
      );

      final id = await coordinator.add();

      expect(id, isNull);
      expect(routeOpened, isTrue);
      expect(refreshed, isTrue);
    },
  );

  test(
    'does not refresh when a launched quick-create flow is cancelled',
    () async {
      final launcher = _FakeLauncher();
      var refreshed = false;
      final coordinator = ProductColorQuickAddCoordinator(
        canManage: true,
        launcher: launcher,
        openOwnerRoute: () async {},
        refreshAfterReturn: () async => refreshed = true,
      );

      final id = await coordinator.add();

      expect(id, isNull);
      expect(refreshed, isFalse);
    },
  );
}
