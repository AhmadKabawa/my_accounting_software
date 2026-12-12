import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/dialogs/barcode_print_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcode_print_keys.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  const variants = [
    ProductBarcodeVariant(
      id: 11,
      sku: 'SKU-11',
      colorName: 'Navy',
      sizeName: 'M',
    ),
    ProductBarcodeVariant(
      id: 12,
      sku: 'SKU-12',
      colorName: 'Black',
      sizeName: 'L',
    ),
  ];

  Widget host(Widget child, {TextDirection direction = TextDirection.ltr}) =>
      buildTestApp(
        direction: direction,
        home: Scaffold(body: child),
      );

  testWidgets('selects all eligible variants and starts with one copy', (
    tester,
  ) async {
    await tester.pumpWidget(host(const BarcodePrintDialog(variants: variants)));

    expect(find.text('SKU-11 · Navy · M'), findsOneWidget);
    expect(find.text('SKU-12 · Black · L'), findsOneWidget);
    expect(find.text('Total labels: 2'), findsOneWidget);
    expect(find.byType(AppTextField), findsAtLeastNWidgets(1));
    expect(tester.widget<AppButton>(find.widgetWithText(AppButton, 'Print')).onPressed,
        isNotNull);
  });

  testWidgets('selection changes update the total label count', (tester) async {
    await tester.pumpWidget(host(const BarcodePrintDialog(variants: variants)));

    await tester.tap(find.text('SKU-12 · Black · L'));
    await tester.pump();

    expect(find.text('Total labels: 1'), findsOneWidget);
  });


  testWidgets('empty selection disables printing with a clear message', (
    tester,
  ) async {
    await tester.pumpWidget(host(const BarcodePrintDialog(variants: variants)));

    await tester.tap(find.text('SKU-11 · Navy · M'));
    await tester.pump();
    await tester.tap(find.text('SKU-12 · Black · L'));
    await tester.pump();

    expect(tester.widget<AppButton>(find.widgetWithText(AppButton, 'Print')).onPressed,
        isNull);
    expect(find.text('Select at least one variant.'), findsOneWidget);
  });

  testWidgets('copy limit disables submission and explains the limit', (
    tester,
  ) async {
    await tester.pumpWidget(host(const BarcodePrintDialog(variants: variants)));

    final copiesField = find.byWidgetPredicate(
      (widget) =>
          widget is AppTextField && widget.labelKey == BarcodePrintKeys.copies,
    );
    await tester.enterText(
      find.descendant(of: copiesField, matching: find.byType(TextFormField)),
      '51',
    );
    await tester.pump();

    final button = tester.widget<AppButton>(
      find.widgetWithText(AppButton, 'Print'),
    );
    expect(button.onPressed, isNull);
    expect(
      find.text(
        'Print limit exceeded. Maximum 50 copies per label and 500 labels total.',
      ),
      findsOneWidget,
    );
  });

  for (final direction in TextDirection.values) {
    for (final width in [360.0, 900.0]) {
      testWidgets('dialog lays out at $width in $direction', (tester) async {
        setScreenSize(tester, Size(width, 900));
        await tester.pumpWidget(
          host(
            const BarcodePrintDialog(variants: variants),
            direction: direction,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
