import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_module.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_read_modules.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_task_keys.dart';

void main() {
  test(
    'barcode/unit/status register read-only and use existing read permissions',
    () async {
      final registry = ProductModuleRegistry();
      var barcodeReads = 0;
      registerProductReadModules(
        registry,
        barcodes: (_) async {
          barcodeReads++;
          return const Right<Failure, ProductReadFacts>({
            1: ['barcode'],
          });
        },
        units: (_) async => const Right<Failure, ProductReadFacts>({
          1: ['unit'],
        }),
      );
      bool canManage(Permission permission) =>
          const Permission('catalog.manage').covers(permission);
      bool canView(Permission permission) =>
          const Permission('catalog.view').covers(permission);
      expect(
        registry.visible(canManage).map((module) => module.id),
        unorderedEquals(['barcode', 'unit', 'status']),
      );
      expect(registry.visible(canView).map((module) => module.id), ['status']);
      expect(
        registry.visible(canManage).every((module) => module.readOnly),
        isTrue,
      );
      expect(barcodeReads, 0);
      await registry.resolve('barcode', canManage)!.load(1);
      expect(barcodeReads, 1);
    },
  );

  test('unavailable and denied modules cannot be resolved or loaded', () async {
    var calls = 0;
    final registry = ProductModuleRegistry();
    registry.register(
      ProductModule(
        id: 'cost',
        title: ProductTaskKeys.accountingCost,
        view: const Permission('costs.view'),
        act: const Permission('costs.manage'),
        scopes: const {},
        load: (_) async {
          calls++;
          return const Right<Failure, Object?>(null);
        },
        buildPanel: (_, _) => const SizedBox.shrink(),
        activityModule: 'cost',
      ),
    );
    final denied = registry.resolve(
      'cost',
      (p) => p.value == 'inventory.adjust',
    );
    expect(denied, isNull);
    expect(calls, 0);
    final allowed = registry.resolve('cost', (p) => p.value == 'costs.view');
    expect(allowed, isNotNull);
    await allowed!.load(1);
    expect(calls, 1);
  });
}
