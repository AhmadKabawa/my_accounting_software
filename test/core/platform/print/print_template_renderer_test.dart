import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

PrintTemplate _template({
  double widthMm = 50,
  double? heightMm = 30,
  PrintTemplateKind kind = PrintTemplateKind.label,
  PrintSheetLayout? sheet,
  List<PrintTemplateElement> elements = const [PrintStaticTextElement('Label')],
}) => PrintTemplate(
  id: 'test.print',
  name: 'Test print',
  kind: kind,
  printerRole: PrinterRole.label,
  widthMm: widthMm,
  heightMm: heightMm,
  schemaVersion: 1,
  sheet: sheet,
  elements: elements,
);

ComposedDocument _document(
  PrintTemplate template,
  List<ComposedRecord> records,
) => ComposedDocument(template: template, records: records, issues: const []);

void main() {
  testWidgets('renders image elements and template backgrounds', (tester) async {
    final bytes = await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawColor(const ui.Color(0xFFFF0000), ui.BlendMode.src);
      final picture = recorder.endRecording();
      final image = await picture.toImage(2, 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      picture.dispose();
      return Uint8List.fromList(data!.buffer.asUint8List());
    });
    expect(bytes, isNotNull);
    final loader = PrintImageLoader(
      baseUrl: 'https://example.supabase.co',
      readBytes: (_) async => bytes!,
    );
    const imageElement = PrintImageElement(
      assetPath: 'templates/logo.png',
      widthMm: 20,
      heightMm: 10,
    );
    final template = _template(elements: const [imageElement]).copyWith(
      schemaVersion: 2,
      background: const PrintTemplateBackground(
        assetPath: 'templates/background.png',
        fit: PrintImageFit.cover,
      ),
    );
    final record = ComposedRecord([
      const ComposedElement(templateElement: imageElement),
    ]);
    final rendered = await tester.runAsync(
      () => PrintTemplateRenderer(imageLoader: loader).render(
        _document(template, [record]),
        dpi: 203,
      ),
    );
    expect(rendered, isNotNull);
    expect(rendered!.hasBlockingIssues, isFalse);
    expect(rendered.pages.single.rgba, isNotEmpty);
  });

  testWidgets('renders physical page dimensions at the requested DPI', (
    tester,
  ) async {
    final template = _template();
    final document = _document(template, [
      ComposedRecord([
        ComposedElement(templateElement: PrintStaticTextElement('Label')),
      ]),
    ]);
    final rendered = await tester.runAsync(
      () => PrintTemplateRenderer().render(document, dpi: 203),
    );

    expect(rendered, isNotNull);
    final renderedDocument = rendered!;
    expect(renderedDocument.pages.single.widthPx, 400);
    expect(renderedDocument.pages.single.heightPx, 240);
    final png = await tester.runAsync(
      () => renderedDocument.pages.single.toPng(),
    );
    expect(png, isNotNull);
    expect(png!.take(8).toList(), [137, 80, 78, 71, 13, 10, 26, 10]);
  });


  testWidgets('keeps RGBA for ESC/POS without encoding an unused PNG', (
    tester,
  ) async {
    final rendered = await tester.runAsync(
      () => PrintTemplateRenderer().render(
        _document(_template(), [
          ComposedRecord([
            ComposedElement(templateElement: PrintStaticTextElement('Label')),
          ]),
        ]),
        dpi: 203,
        includeRaster: false,
      ),
    );

    expect(rendered, isNotNull);
    final page = rendered!.pages.single;
    expect(page.rgba, hasLength(page.widthPx * page.heightPx * 4));
    await expectLater(page.toPng(), throwsStateError);
  });

  testWidgets('distributes sheet records over grid pages', (tester) async {
    final template = _template(
      widthMm: 100,
      heightMm: 80,
      kind: PrintTemplateKind.sheet,
      sheet: const PrintSheetLayout(
        columns: 2,
        rows: 2,
        cellWidthMm: 45,
        cellHeightMm: 35,
        gapXMm: 5,
        gapYMm: 5,
      ),
    );
    final records = List.generate(
      5,
      (_) => ComposedRecord([
        ComposedElement(templateElement: PrintStaticTextElement('Label')),
      ]),
    );
    final rendered = await tester.runAsync(
      () => PrintTemplateRenderer().render(
        _document(template, records),
        dpi: 203,
      ),
    );

    expect(rendered, isNotNull);
    final renderedDocument = rendered!;
    expect(renderedDocument.pages, hasLength(2));
    expect(renderedDocument.pages.first.labelCount, 4);
    expect(renderedDocument.pages.last.labelCount, 1);
  });

  testWidgets('derives physical page height for a sheet without heightMm', (
    tester,
  ) async {
    final template = _template(
      widthMm: 100,
      heightMm: null,
      kind: PrintTemplateKind.sheet,
      sheet: const PrintSheetLayout(
        columns: 2,
        rows: 2,
        cellWidthMm: 45,
        cellHeightMm: 35,
        gapXMm: 5,
        gapYMm: 5,
      ),
    );
    final record = ComposedRecord([
      ComposedElement(templateElement: PrintStaticTextElement('Label')),
    ]);
    final rendered = await tester.runAsync(
      () => PrintTemplateRenderer().render(
        _document(template, [record]),
        dpi: 203,
      ),
    );

    expect(rendered, isNotNull);
    expect(rendered!.template.heightMm, isNull);
    expect(rendered.template.resolvedHeightMm, 75);
    expect(rendered.pages.single.heightPx, 600);
    expect(rendered.hasBlockingIssues, isFalse);
  });

  testWidgets('drops low-priority text and reports remaining overflow', (
    tester,
  ) async {
    const lowPriority = PrintTextFieldElement(
      fieldId: 'optional',
      fontSizePt: 24,
      priority: 0,
    );
    const highPriority = PrintTextFieldElement(
      fieldId: 'required',
      fontSizePt: 24,
      priority: 10,
    );
    final template = _template(
      heightMm: 8,
      elements: const [lowPriority, highPriority],
    );
    final record = ComposedRecord([
      ComposedElement(
        templateElement: lowPriority,
        value: PrintTextValue(List.filled(100, 'optional ').join()),
      ),
      ComposedElement(
        templateElement: highPriority,
        value: PrintTextValue(List.filled(100, 'required ').join()),
      ),
    ]);
    final rendered = await tester.runAsync(
      () => PrintTemplateRenderer().render(
        _document(template, [record]),
        dpi: 203,
      ),
    );

    expect(rendered, isNotNull);
    final renderedDocument = rendered!;
    expect(
      renderedDocument.issues.map((issue) => issue.reason),
      contains(PrintLayoutIssueReason.elementDropped),
    );
    expect(renderedDocument.hasBlockingIssues, isTrue);
    expect(
      renderedDocument.issues.map((issue) => issue.reason),
      contains(PrintLayoutIssueReason.contentOverflow),
    );
  });

  testWidgets('a barcode that cannot fit is a blocking issue', (tester) async {
    const barcode = PrintBarcodeElement(
      fieldId: 'barcode',
      symbology: BarcodeSymbology.code128,
      heightMm: 8,
    );
    final template = _template(widthMm: 10, elements: const [barcode]);
    final record = ComposedRecord([
      ComposedElement(
        templateElement: barcode,
        value: PrintBarcodeValue('12345678901234567890'),
      ),
    ], sourceIndex: 7);
    final rendered = await tester.runAsync(
      () => PrintTemplateRenderer().render(
        _document(template, [record, record, record]),
        dpi: 203,
      ),
    );

    expect(rendered, isNotNull);
    expect(
      rendered!.issues
          .where((i) => i.reason == PrintLayoutIssueReason.barcodeTooWide)
          .map((i) => i.sourceRecordIndex),
      [7],
    );
    final renderedDocument = rendered;
    expect(
      renderedDocument.issues.map((issue) => issue.reason),
      contains(PrintLayoutIssueReason.barcodeTooWide),
    );
    expect(renderedDocument.hasBlockingIssues, isTrue);
  });

  testWidgets('a one-dot barcode module is reported as low density', (
    tester,
  ) async {
    const barcode = PrintBarcodeElement(
      fieldId: 'barcode',
      symbology: BarcodeSymbology.code128,
      heightMm: 8,
    );
    final template = _template(elements: const [barcode]);
    final record = ComposedRecord([
      ComposedElement(
        templateElement: barcode,
        value: PrintBarcodeValue('ABCDEFGHIJKLMNOPQRST'),
      ),
    ]);
    final rendered = await tester.runAsync(
      () => PrintTemplateRenderer().render(
        _document(template, [record]),
        dpi: 203,
      ),
    );

    expect(rendered, isNotNull);
    final renderedDocument = rendered!;
    expect(
      renderedDocument.issues.map((issue) => issue.reason),
      contains(PrintLayoutIssueReason.barcodeLowDensity),
    );
    expect(renderedDocument.hasBlockingIssues, isFalse);
  });
  testWidgets('renders money values as black text on a white background', (
    tester,
  ) async {
    const price = PrintTextFieldElement(
      fieldId: 'price',
      fontSizePt: 10,
      bold: true,
    );
    final record = ComposedRecord([
      ComposedElement(
        templateElement: price,
        value: PrintMoneyValue(
          Money.parse('12.34', 1),
          const CurrencyDisplay(currencyId: 1, decimalPlaces: 2),
        ),
      ),
    ]);
    final rendered = await tester.runAsync(
      () => PrintTemplateRenderer().render(
        _document(_template(elements: const [price]), [record]),
        dpi: 203,
        includeRaster: true,
      ),
    );

    expect(rendered, isNotNull);
    final page = rendered!.pages.single;
    var blackPixels = 0;
    var whitePixels = 0;
    for (var y = 8; y < 80; y++) {
      for (var x = 8; x < page.widthPx - 8; x++) {
        final offset = (y * page.widthPx + x) * 4;
        final red = page.rgba[offset];
        final green = page.rgba[offset + 1];
        final blue = page.rgba[offset + 2];
        if (red == 0 && green == 0 && blue == 0) {
          blackPixels++;
        } else if (red == 255 && green == 255 && blue == 255) {
          whitePixels++;
        }
      }
    }

    expect(blackPixels, greaterThan(0));
    // Inverted rendering used a full-width black rectangle; ordinary text
    // should occupy only a small fraction of the white paper area.
    expect(blackPixels, lessThan(whitePixels));
  });
  testWidgets('70x50 price keeps template typography on white paper', (
    tester,
  ) async {
    const price = PrintTextFieldElement(
      fieldId: 'price',
      fontSizePt: 16,
      bold: true,
      alignment: PrintTextAlignment.center,
    );
    final record = ComposedRecord([
      ComposedElement(
        templateElement: price,
        value: PrintMoneyValue(
          Money.parse('12.34', 1),
          const CurrencyDisplay(currencyId: 1, decimalPlaces: 2),
        ),
      ),
    ]);
    final rendered = await tester.runAsync(
      () => PrintTemplateRenderer().render(
        _document(
          _template(widthMm: 70, heightMm: 50, elements: const [price]),
          [record],
        ),
        dpi: 203,
        includeRaster: true,
      ),
    );

    expect(rendered, isNotNull);
    final page = rendered!.pages.single;
    var blackPixels = 0;
    var whitePixels = 0;
    for (var y = 8; y < page.heightPx - 8; y++) {
      for (var x = 8; x < page.widthPx - 8; x++) {
        final offset = (y * page.widthPx + x) * 4;
        final red = page.rgba[offset];
        final green = page.rgba[offset + 1];
        final blue = page.rgba[offset + 2];
        if (red == 0 && green == 0 && blue == 0) {
          blackPixels++;
        } else if (red == 255 && green == 255 && blue == 255) {
          whitePixels++;
        }
      }
    }

    expect(blackPixels, greaterThan(0));
    expect(blackPixels, lessThan(whitePixels));
  });

}

