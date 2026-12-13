import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/labels/barcode_label.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/labels/barcode_label_document.dart';

void main() {
  BarcodeLabel label({
    required String barcode,
    required String type,
    String sku = 'SKU-01',
    String? name = 'Product',
    String? color = 'Navy',
    String? size = 'M',
  }) => BarcodeLabel(
    barcode: barcode,
    barcodeType: type,
    sku: sku,
    productName: name,
    colorName: color,
    sizeName: size,
  );

  test('renders all seven supported barcode formats', () {
    final labels = [
      label(barcode: '4006381333931', type: 'EAN13'),
      label(barcode: '96385074', type: 'EAN8'),
      label(barcode: '036000291452', type: 'UPC'),
      label(barcode: '04252614', type: 'UPCE'),
      label(barcode: 'CODE128-A', type: 'CODE128'),
      label(barcode: 'CODE39-A', type: 'CODE39'),
      label(barcode: '10012345000017', type: 'ITF14'),
    ];
    final document = BarcodeLabelDocument(labels: labels);
    final payload = document.render(PrintFormat.html) as HtmlPrintPayload;

    expect(document.skippedLabels, isEmpty);
    expect(document.printableLabels, hasLength(labels.length));
    expect(RegExp(r'<section class="label">').allMatches(payload.html),
        hasLength(labels.length));
  });

  test('invalid and unsupported barcodes are reported as skipped', () {
    final document = BarcodeLabelDocument(
      labels: [
        label(barcode: '4006381333932', type: 'EAN13'),
        label(barcode: 'abc', type: 'NOT-A-TYPE'),
      ],
    );

    expect(document.skippedLabels, hasLength(2));
    expect(document.printableLabels, isEmpty);
  });

  test('optional product, color and size lines are omitted when empty', () {
    final document = BarcodeLabelDocument(
      labels: [
        label(
          barcode: 'CODE128-A',
          type: 'CODE128',
          name: '',
          color: '',
          size: null,
        ),
      ],
    );
    final printable = document.printableLabels.single;
    expect(printable.lines, ['SKU-01']);
  });

  test('caches printable and skipped label rendering', () {
    final document = BarcodeLabelDocument(
      labels: [label(barcode: 'CODE128-A', type: 'CODE128')],
    );

    expect(identical(document.printableLabels, document.printableLabels), isTrue);
    expect(identical(document.skippedLabels, document.skippedLabels), isTrue);
  });

  test('prints the barcode value as the human-readable caption', () {
    final document = BarcodeLabelDocument(
      labels: [label(barcode: 'CODE128-A', type: 'CODE128')],
    );
    final html = (document.render(PrintFormat.html) as HtmlPrintPayload).html;

    expect(html, contains('class="caption" dir="ltr">CODE128-A</div>'));
  });

  test('escapes barcode caption content before rendering', () {
    final document = BarcodeLabelDocument(
      labels: [
        label(barcode: '<script>&', type: 'CODE128'),
      ],
    );
    final html = (document.render(PrintFormat.html) as HtmlPrintPayload).html;

    expect(html, contains('&lt;script&gt;&amp;'));
    expect(html, isNot(contains('<script>')));
  });

  test('label text is escaped by the shared HTML renderer', () {
    final document = BarcodeLabelDocument(
      labels: [
        label(
          barcode: 'CODE128-A',
          type: 'CODE128',
          name: '<Product>',
          sku: 'A&B',
          color: 'Navy "Blue"',
          size: "M's",
        ),
      ],
    );
    final html = (document.render(PrintFormat.html) as HtmlPrintPayload).html;

    expect(html, contains('&lt;Product&gt;'));
    expect(html, contains('A&amp;B'));
    expect(html, contains('&quot;Blue&quot;'));
    expect(html, contains('M&#39;s'));
  });
}
