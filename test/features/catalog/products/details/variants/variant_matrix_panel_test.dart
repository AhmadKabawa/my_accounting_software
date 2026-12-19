import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variant_draft.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variant_unit_record.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/sections/variant_matrix_panel.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  setUp(() => useTranslations(const Locale('en')));

  testWidgets(
    'generation dialog defaults to all axes and updates the preview',
    (tester) async {
      final changes = <List<({String? colorKey, int? sizeId, String sku})>>[];
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Scaffold(
            body: VariantMatrixPanel(
              productId: 7,
              colors: const [
                VariantColorOption(key: 'id:7', name: 'Navy', id: 7),
                VariantColorOption(key: 'id:8', name: 'Olive', id: 8),
              ],
              sizes: const [
                VariantSizeOption(id: 10, name: 'Small', code: 'S'),
                VariantSizeOption(id: 20, name: 'Medium', code: 'M'),
              ],
              rows: const [],
              modelCode: 'TS01',
              units: const [VariantUnitRecord(id: 1, name: 'Piece')],
              selectedUnitId: null,
              enabled: true,
              onUnitChanged: (_) {},
              onSelectionChanged: changes.add,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Generate variants'));
      await tester.pumpAndSettle();
      expect(find.text('Combinations: 4 / 200'), findsOneWidget);
      await tester.tap(find.text('Olive'));
      await tester.pumpAndSettle();
      expect(find.text('Combinations: 2 / 200'), findsOneWidget);
      await tester.tap(find.text('Generate variants').last);
      await tester.pumpAndSettle();

      expect(changes, hasLength(1));
      expect(changes.single, hasLength(2));
      expect(changes.single.map((item) => item.colorKey), everyElement('id:7'));
      expect(changes.single.map((item) => item.sku), everyElement(''));
    },
  );

  testWidgets('empty axes do not generate a no-color no-size combination', (
    tester,
  ) async {
    final changes = <List<({String? colorKey, int? sizeId, String sku})>>[];
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: VariantMatrixPanel(
            productId: 7,
            colors: const [],
            sizes: const [],
            rows: const [],
            modelCode: 'TS01',
            units: const [VariantUnitRecord(id: 1, name: 'Piece')],
            selectedUnitId: null,
            enabled: true,
            onUnitChanged: (_) {},
            onSelectionChanged: changes.add,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Generate variants'));
    await tester.pumpAndSettle();
    expect(find.text('Combinations: 0 / 200'), findsOneWidget);
    expect(find.text('Select at least one color or size.'), findsOneWidget);
    await tester.tap(find.text('Generate variants').last);
    await tester.pumpAndSettle();

    expect(changes, isEmpty);
  });

  testWidgets('existing inactive combinations are previewed for reactivation', (
    tester,
  ) async {
    final changes = <List<({String? colorKey, int? sizeId, String sku})>>[];
    final saved = VariantDraft(
      id: 91,
      productColorId: 7,
      sizeId: 10,
      sku: 'SAVED-91',
      isProtected: true,
    );
    final inactive = VariantDraft(
      id: 92,
      productColorId: 8,
      sizeId: 20,
      sku: 'INACTIVE-92',
      isActive: false,
      isProtected: true,
    );

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: VariantMatrixPanel(
            productId: 7,
            colors: const [
              VariantColorOption(key: 'id:7', name: 'Navy', id: 7),
              VariantColorOption(key: 'id:8', name: 'Olive', id: 8),
            ],
            sizes: const [
              VariantSizeOption(id: 10, name: 'Small', code: 'S'),
              VariantSizeOption(id: 20, name: 'Medium', code: 'M'),
            ],
            rows: [saved, inactive],
            modelCode: 'TS01',
            units: const [
              VariantUnitRecord(id: 1, name: 'Piece', symbol: 'pc'),
            ],
            selectedUnitId: null,
            enabled: true,
            onUnitChanged: (_) {},
            onSelectionChanged: changes.add,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Generate variants'));
    await tester.pumpAndSettle();
    expect(find.text('Already exists'), findsNothing);
    expect(find.text('Will be reactivated'), findsOneWidget);
    await tester.tap(find.text('Generate variants').last);
    await tester.pumpAndSettle();

    expect(changes.single, hasLength(3));
    expect(
      changes.single.any(
        (item) => item.colorKey == 'id:8' && item.sizeId == 20,
      ),
      isTrue,
    );
    expect(
      changes.single.any(
        (item) => item.colorKey == 'id:7' && item.sizeId == 10,
      ),
      isFalse,
    );
  });
}
