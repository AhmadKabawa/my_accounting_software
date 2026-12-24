import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/product_variant_batch.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/product_variant_record.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_scope.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_module.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_read_modules.dart';
import '../../../../helpers/localized_app.dart';

void main() {
  testWidgets(
    'read-only barcode panel shows only scoped records at required sizes',
    (tester) async {
      addTearDown(tester.view.reset);
      final registry = ProductModuleRegistry();
      registerProductReadModules(
        registry,
        loadBatch: (_, kind) async => Right(
          ProductVariantBatch(
            kind: kind,
            updatedAt: DateTime.utc(2026, 12, 1),
            variants: const [
              ProductVariantRecord(id: 1, sku: 'A'),
              ProductVariantRecord(id: 2, sku: 'B'),
            ],
            barcodes: [
              for (final (id, value) in [
                (1, 'visible-code'),
                (2, 'hidden-code'),
              ])
                ProductBarcodeEntry(
                  variantId: id,
                  barcode: value,
                  barcodeType: 'EAN13',
                  source: 'internal',
                  isPrimary: true,
                  isActive: true,
                ),
            ],
          ),
        ),
        saveBatch: (_, _, _) async => const Right(unit),
      );
      final module = registry.resolve('barcode', (_) => true)!;
      final data = (await module.load(1)).getOrElse(() => null);
      final product = ProductContext(
        id: 1,
        name: 'Model',
        modelCode: 'M1',
        status: 'published',
        activeCount: 2,
        inactiveCount: 0,
        colors: const [],
        sizes: const [],
        variants: const [
          ProductContextVariant(id: 1, sku: 'A', active: true),
          ProductContextVariant(id: 2, sku: 'B', active: true),
        ],
      );
      final controller = WorkPanelController<VariantScope<int>>();
      addTearDown(controller.dispose);
      for (final width in [360.0, 600.0, 900.0, 1200.0]) {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        for (final direction in TextDirection.values) {
          final locale = direction == TextDirection.rtl
              ? const Locale('ar')
              : const Locale('en');
          useTranslations(locale);
          for (final theme in [AppTheme.light(), AppTheme.dark()]) {
            await tester.pumpWidget(
              buildTestApp(
                locale: locale,
                direction: direction,
                theme: theme,
                home: Scaffold(
                  body: module.buildPanel(
                    ProductModuleRequest(
                      product: product,
                      initialScope: const SingleVariant<int>(1),
                      readOnly: true,
                      controller: controller,
                      invalidate: () {},
                      onClose: () {},
                    ),
                    data,
                  ),
                ),
              ),
            );
            await tester.pump();
            expect(find.text('visible-code'), findsOneWidget);
            expect(find.text('hidden-code'), findsNothing);
            expect(tester.takeException(), isNull);
          }
        }
      }
    },
  );
}
