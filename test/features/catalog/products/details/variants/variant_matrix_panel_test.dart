import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_cell.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variant_draft.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variant_unit_record.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/sections/variant_matrix_panel.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  setUp(() => useTranslations(const Locale('en')));

  testWidgets('preview axis changes rebuild the matrix', (tester) async {
    var colors = const [
      VariantColorOption(key: 'id:7', name: 'Navy', id: 7),
      VariantColorOption(key: 'id:8', name: 'Olive', id: 8),
    ];
    const sizes = [
      VariantSizeOption(id: 10, name: 'Small', code: 'S'),
      VariantSizeOption(id: 20, name: 'Medium', code: 'M'),
    ];

    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.ltr,
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => Column(
            children: [
              TextButton(
                onPressed: () => setState(() => colors = [colors.first]),
                child: const Text('Remove color'),
              ),
              Expanded(
                child: VariantMatrixPanel(
                  productId: 7,
                  colors: colors,
                  sizes: sizes,
                  rows: const [],
                  modelCode: 'TS01',
                  units: const [VariantUnitRecord(id: 1, name: 'Piece')],
                  selectedUnitId: null,
                  enabled: true,
                  onUnitChanged: (_) {},
                  onSelectionChanged: (_) {},
                ),
              ),
            ],
          ),
        ),
      ),
    ));

    expect(find.byType(MatrixCell), findsNWidgets(4));
    await tester.tap(find.text('Remove color'));
    await tester.pump();
    expect(find.byType(MatrixCell), findsNWidgets(2));
  });

  testWidgets('empty axes show no-color and no-size combinations', (tester) async {
    await tester.pumpWidget(buildTestApp(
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
          onSelectionChanged: (_) {},
        ),
      ),
    ));

    expect(find.text('No color'), findsOneWidget);
    expect(find.text('No size'), findsOneWidget);
  });

  testWidgets('existing combinations are locked and enabling a cell generates its SKU', (tester) async {
    final changes = <List<({String? colorKey, int? sizeId, String sku})>>[];
    final saved = VariantDraft(
      id: 91,
      productColorId: 7,
      sizeId: 10,
      sku: 'SAVED-91',
      isProtected: true,
    );

    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.ltr,
      home: Scaffold(
        body: SingleChildScrollView(
          child: VariantMatrixPanel(
            productId: 7,
            colors: const [
              VariantColorOption(key: 'id:7', name: 'Navy', id: 7),
              VariantColorOption(key: 'id:8', name: 'Olive', id: 8),
            ],
            sizes: const [
              VariantSizeOption(id: 10, name: 'Small', code: 'S'),
              VariantSizeOption(id: 20, name: 'Medium', code: 'M'),
            ],
            rows: [saved],
            modelCode: 'TS01',
            units: const [VariantUnitRecord(id: 1, name: 'Piece', symbol: 'pc')],
            selectedUnitId: null,
            enabled: true,
            onUnitChanged: (_) {},
            onSelectionChanged: changes.add,
          ),
        ),
      ),
    ));

    expect(find.byType(MatrixCell), findsNWidgets(4));
    expect(find.byTooltip('Enable cell'), findsNWidgets(3));
    final lockedField = tester.widget<TextField>(
      find.descendant(
        of: find.byType(MatrixCell).first,
        matching: find.byType(TextField),
      ),
    );
    expect(lockedField.enabled, isFalse);

    await tester.tap(find.byTooltip('Enable cell').first);
    await tester.pump();

    expect(changes, hasLength(1));
    expect(changes.single, hasLength(1));
    expect(changes.single.single.colorKey, 'id:7');
    expect(changes.single.single.sizeId, 20);
    expect(changes.single.single.sku, 'TS01-C7-M');
  });
}
