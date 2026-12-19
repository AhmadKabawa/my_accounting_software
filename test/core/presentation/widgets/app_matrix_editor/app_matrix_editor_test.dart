import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_cell.dart';

import '../../../../helpers/localized_app.dart';
import '../../../../helpers/test_key.dart';

void main() {
  const rows = [
    MatrixAxisItem(id: 'r1', label: 'Red'),
    MatrixAxisItem(id: 'r2', label: 'Blue'),
  ];
  const columns = [
    MatrixAxisItem(id: 's', label: 'S'),
    MatrixAxisItem(id: 'm', label: 'M'),
  ];
  const layers = [
    MatrixLayer(
      id: 'price',
      labelKey: TestKey('Price'),
      kind: MatrixValueKind.money,
    ),
    MatrixLayer(
      id: 'qty',
      labelKey: TestKey('Qty'),
      kind: MatrixValueKind.integer,
    ),
  ];

  setUp(() => useTranslations(const Locale('en')));

  Widget host(MatrixController controller, {AppMatrixLayout? layout}) =>
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: SingleChildScrollView(
            child: AppMatrixEditor(
              controller: controller,
              layout: layout ?? AppMatrixLayout.grid,
            ),
          ),
        ),
      );

  MatrixController build() =>
      MatrixController(rows: rows, columns: columns, layers: layers);

  testWidgets('shows one cell per combination and the layer chips', (
    tester,
  ) async {
    final controller = build();
    await tester.pumpWidget(host(controller));

    expect(find.byType(MatrixCell), findsNWidgets(4));
    expect(find.text('Price'), findsOneWidget);
    expect(find.text('Qty'), findsOneWidget);
    expect(find.text('Red'), findsOneWidget);
    expect(find.text('M'), findsOneWidget);
  });

  testWidgets('typing in a cell and submitting writes to the controller', (
    tester,
  ) async {
    final controller = build();
    await tester.pumpWidget(host(controller));

    await tester.enterText(find.byType(TextField).first, '25');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(
      controller.valueOf('price', const MatrixCellKey('r1', 's')).text,
      '25',
    );
  });

  testWidgets('outside changes show up in the cells', (tester) async {
    final controller = build();
    await tester.pumpWidget(host(controller));

    controller.apply(
      'price',
      const MatrixScope.all(),
      MatrixOperation.setValue,
      input: '7',
    );
    await tester.pump();

    expect(find.text('7'), findsNWidgets(4));
  });

  testWidgets('switching the layer shows that layer values', (tester) async {
    final controller = build()
      ..setCell('qty', const MatrixCellKey('r2', 'm'), '9');
    await tester.pumpWidget(host(controller));
    expect(find.text('9'), findsNothing);

    await tester.tap(find.text('Qty'));
    await tester.pump();

    expect(find.text('9'), findsOneWidget);
  });

  testWidgets('cards layout renders the same cells', (tester) async {
    final controller = build();
    await tester.pumpWidget(host(controller, layout: AppMatrixLayout.cards));

    expect(find.byType(MatrixCell), findsNWidgets(4));
  });

  testWidgets('readOnly hides edit toolbar and disables text entry', (
    tester,
  ) async {
    final controller = build()
      ..setCell('price', const MatrixCellKey('r1', 's'), '12');
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: SingleChildScrollView(
            child: AppMatrixEditor(
              controller: controller,
              layout: AppMatrixLayout.grid,
              readOnly: true,
              showToolbar: false,
              showAxisMenus: false,
            ),
          ),
        ),
      ),
    );

    expect(find.text('12'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.enabled, isFalse);
  });

  testWidgets('supports custom cellBuilder', (tester) async {
    final controller = build();
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: SingleChildScrollView(
            child: AppMatrixEditor(
              controller: controller,
              layout: AppMatrixLayout.grid,
              showToolbar: false,
              showAxisMenus: false,
              cellBuilder: (context, ctrl, layer, key) =>
                  Text('${key.rowId}:${key.columnId}'),
            ),
          ),
        ),
      ),
    );

    expect(find.text('r1:s'), findsOneWidget);
    expect(find.text('r2:m'), findsOneWidget);
  });
}
