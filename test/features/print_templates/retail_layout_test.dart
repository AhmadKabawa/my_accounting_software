import 'dart:io';

import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_fields.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_receipt_document.dart';
import 'package:accounting_software/app/features/print_templates/presentation/editor/print_template_json_transfer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('IBMPlexSansArabic');
    for (final weight in ['Regular', 'Bold']) {
      font.addFont(rootBundle.load(
        'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-$weight.ttf',
      ));
    }
    await font.load();
    await (FontLoader('IBMPlexMono')..addFont(
      rootBundle.load('assets/fonts/IBM_Plex_Mono/IBMPlexMono-Regular.ttf'),
    )).load();
  });

  Future<void> verify(WidgetTester tester, String name, ComposedDocument doc) async {
    final result = await tester.runAsync(() async {
      final rendered = await PrintTemplateRenderer().render(doc, dpi: 203);
      if (Platform.environment['CI'] == 'true' && rendered.pages.isNotEmpty) {
        final dir = Directory('pos-frontend-evidence')..createSync(recursive: true);
        await File('${dir.path}/print-$name.png').writeAsBytes(await rendered.pages.first.toPng());
      }
      return rendered;
    });
    expect(result, isNotNull);
    expect(result!.pages, hasLength(1));
    expect(result.issues.map((issue) => issue.reason), isEmpty);
  }

  for (final name in ['price', 'specs']) {
    testWidgets('import and render retail $name without dropping content', (tester) async {
      final imported = PrintTemplateJsonTransfer.importJson(
        File('docs/print/$name.json').readAsStringSync(),
      ) as PrintTemplateImportReady;
      final template = imported.template;
      final builtin = BuiltInPrintTemplates.all.singleWhere((t) => t.id.startsWith('builtin.$name.'));
      expect(template.elements, builtin.elements);
      expect(template.widthMm, builtin.widthMm);
      expect(template.heightMm, builtin.heightMm);
      const usd = CurrencyDisplay(currencyId: 1, decimalPlaces: 2, label: 'USD');
      final record = PrintRecord({
        'productName': const PrintTextValue('سترة تدريب خفيفة'),
        'sku': const PrintTextValue('TR-108'),
        'brand': const PrintTextValue('VAUDE'),
        'modelCode': const PrintTextValue('108'),
        'size': const PrintTextValue('XL'),
        'color': const PrintTextValue('أزرق'),
        'price': PrintMoneyValue(Money.parse('89', 1), usd),
        'previousPrice': PrintMoneyValue(Money.parse('119', 1), usd, strikeThrough: true),
        'materials': PrintListValue(['قطن 80%', 'بوليستر 20%']),
        'fabrics': PrintListValue(['نسيج محبوك']),
        'care': PrintListValue(['غسيل عند 30°']),
        'origin': const PrintTextValue('تركيا'),
        'barcode': const PrintBarcodeValue('5901234123457'),
      });
      await verify(tester, name, PrintComposer.compose(
        template: template, records: [record], registry: ProductPrintFields.registry,
      ));
    });
  }

  for (final width in [58.0, 80.0]) {
    testWidgets('structured receipt on $width mm', (tester) async {
      final doc = composePosReceiptDocument(
        widthMm: width, title: 'Invoice', lines: const [], invoiceNumber: 'INV-1064',
        rows: [
          printLine('فاتورة بيع · INV-1064', id: 'title'),
          printRule(), printLine('سترة تدريب خفيفة · أزرق · XL', bold: true),
          printLine('1 × 89.00 USD = 89.00 USD'), printRule(),
          printLine('الإجمالي 89.00 USD', id: 'total'), printRule(),
        ],
      );
      final style = PrintStationery.read({
        'phone': '+000 000 000',
        'layout': File('docs/print/receipt.json').readAsStringSync(),
      });
      await verify(tester, 'receipt-${width.toInt()}', style.apply(doc));
    });
  }
}
