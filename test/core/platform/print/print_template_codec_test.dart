import 'dart:convert';

import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  PrintTemplate sample({List<PrintTemplateElement>? elements}) => PrintTemplate(
    id: 'test.label',
    name: 'Test label',
    kind: PrintTemplateKind.label,
    printerRole: PrinterRole.label,
    widthMm: 50,
    heightMm: 30,
    schemaVersion: 1,
    elements:
        elements ??
        const [
          PrintTextFieldElement(fieldId: 'title', caption: 'Title'),
          PrintStaticTextElement('Sample'),
          PrintBarcodeElement(
            fieldId: 'barcode',
            symbology: BarcodeSymbology.code128,
          ),
        ],
  );

  test('template JSON round-trips', () {
    final decoded = PrintTemplateCodec.decode(
      PrintTemplateCodec.encode(sample()),
    );
    expect(decoded, isA<PrintTemplateDecoded>());
    expect((decoded as PrintTemplateDecoded).template, sample());
  });

  test('v1 definitions remain readable and can be explicitly migrated', () {
    final v1 = PrintTemplateCodec.encode(sample());
    final decoded = PrintTemplateCodec.decode(v1) as PrintTemplateDecoded;
    expect(decoded.template.schemaVersion, 1);
    final migrated = PrintTemplateCodec.migrateToCurrent(v1);
    expect(migrated, isA<PrintTemplateDecoded>());
    final template = (migrated as PrintTemplateDecoded).template;
    expect(template.schemaVersion, PrintTemplateLimits.currentSchemaVersion);
    expect(template.elements, sample().elements);
    final encoded = jsonDecode(PrintTemplateCodec.encode(template)) as Map;
    expect(encoded['schemaVersion'], 2);
  });

  test('v2 image elements and backgrounds round-trip', () {
    final value = sample(elements: const [
      PrintImageElement(
        assetPath: 'templates/logo.png',
        widthMm: 18,
        heightMm: 12,
        fit: PrintImageFit.contain,
      ),
    ]).copyWith(
      schemaVersion: 2,
      background: const PrintTemplateBackground(
        assetPath: 'templates/background.webp',
        fit: PrintImageFit.cover,
      ),
    );
    final decoded = PrintTemplateCodec.decode(PrintTemplateCodec.encode(value));
    expect(decoded, isA<PrintTemplateDecoded>());
    expect((decoded as PrintTemplateDecoded).template, value);
  });

  test('v1 rejects v2 image elements', () {
    final json = jsonDecode(PrintTemplateCodec.encode(sample())) as Map<String, Object?>;
    json['elements'] = [
      {
        'type': 'image',
        'assetPath': 'templates/logo.png',
        'widthMm': 18,
        'heightMm': 12,
        'fit': 'contain',
        'priority': 0,
        'visible': true,
      },
    ];
    expect(PrintTemplateCodec.decode(jsonEncode(json)), isA<PrintTemplateDecodeFailure>());
  });

  test('malformed JSON is rejected with a typed result', () {
    final decoded = PrintTemplateCodec.decode('{broken');
    expect(decoded, isA<PrintTemplateDecodeFailure>());
    expect(
      (decoded as PrintTemplateDecodeFailure).error,
      PrintTemplateDecodeError.malformedJson,
    );
  });

  test('unknown schema versions are rejected', () {
    final json =
        jsonDecode(PrintTemplateCodec.encode(sample())) as Map<String, Object?>;
    json['schemaVersion'] = 999;
    final decoded = PrintTemplateCodec.decode(jsonEncode(json));
    expect(decoded, isA<PrintTemplateDecodeFailure>());
    expect(
      (decoded as PrintTemplateDecodeFailure).error,
      PrintTemplateDecodeError.unknownSchemaVersion,
    );
  });

  test('unknown properties are rejected', () {
    final json =
        jsonDecode(PrintTemplateCodec.encode(sample())) as Map<String, Object?>;
    json['unexpected'] = true;
    final decoded = PrintTemplateCodec.decode(jsonEncode(json));
    expect(decoded, isA<PrintTemplateDecodeFailure>());
    expect(
      (decoded as PrintTemplateDecodeFailure).error,
      PrintTemplateDecodeError.unknownField,
    );
  });

  test('element count above the central limit is rejected', () {
    final value = sample(
      elements: List.generate(
        PrintTemplateLimits.maxElements + 1,
        (_) => const PrintStaticTextElement('x'),
      ),
    );
    final decoded = PrintTemplateCodec.decode(PrintTemplateCodec.encode(value));
    expect(decoded, isA<PrintTemplateDecodeFailure>());
    expect(
      (decoded as PrintTemplateDecodeFailure).error,
      PrintTemplateDecodeError.outOfBounds,
    );
  });

  test('HTML-like markup is rejected in static content', () {
    final value = sample(
      elements: const [PrintStaticTextElement('<script>alert(1)</script>')],
    );
    final decoded = PrintTemplateCodec.decode(PrintTemplateCodec.encode(value));
    expect(decoded, isA<PrintTemplateDecodeFailure>());
    expect(
      (decoded as PrintTemplateDecodeFailure).error,
      PrintTemplateDecodeError.unsafeContent,
    );
  });

  test('dimensions above the central bound are rejected', () {
    final json =
        jsonDecode(PrintTemplateCodec.encode(sample())) as Map<String, Object?>;
    json['widthMm'] = PrintTemplateLimits.maxDimensionMm + 1;
    expect(
      PrintTemplateCodec.decode(jsonEncode(json)),
      isA<PrintTemplateDecodeFailure>(),
    );
  });

  test('static text above the central length bound is rejected', () {
    final value = sample(
      elements: [
        PrintStaticTextElement(
          List.filled(PrintTemplateLimits.maxTextLength + 1, 'x').join(),
        ),
      ],
    );
    expect(
      PrintTemplateCodec.decode(PrintTemplateCodec.encode(value)),
      isA<PrintTemplateDecodeFailure>(),
    );
  });

  test('built-in templates satisfy the codec schema', () {
    for (final template in BuiltInPrintTemplates.all) {
      expect(
        PrintTemplateCodec.decode(PrintTemplateCodec.encode(template)),
        isA<PrintTemplateDecoded>(),
      );
    }
  });

  test('sheet layout round-trips through the optional sheet key', () {
    final value = PrintTemplate(
      id: 'test.sheet',
      name: 'Test sheet',
      kind: PrintTemplateKind.sheet,
      printerRole: PrinterRole.document,
      widthMm: 210,
      heightMm: 297,
      schemaVersion: 1,
      sheet: const PrintSheetLayout(
        columns: 3,
        rows: 8,
        cellWidthMm: 70,
        cellHeightMm: 37,
      ),
      elements: const [PrintStaticTextElement('Label')],
    );
    final decoded = PrintTemplateCodec.decode(PrintTemplateCodec.encode(value));
    expect(decoded, isA<PrintTemplateDecoded>());
    expect((decoded as PrintTemplateDecoded).template.sheet, value.sheet);
  });

  test('sheet templates round-trip a nullable physical height', () {
    final value = PrintTemplate(
      id: 'test.sheet.null-height',
      name: 'Derived sheet',
      kind: PrintTemplateKind.sheet,
      printerRole: PrinterRole.document,
      widthMm: 100,
      heightMm: null,
      schemaVersion: 1,
      sheet: const PrintSheetLayout(
        columns: 2,
        rows: 2,
        cellWidthMm: 45,
        cellHeightMm: 35,
        gapXMm: 5,
        gapYMm: 5,
      ),
      elements: const [PrintStaticTextElement('Label')],
    );
    final decoded = PrintTemplateCodec.decode(PrintTemplateCodec.encode(value));
    expect(decoded, isA<PrintTemplateDecoded>());
    final template = (decoded as PrintTemplateDecoded).template;
    expect(template.heightMm, isNull);
    expect(template.resolvedHeightMm, 75);
    expect(PrintTemplateCodec.encode(template), contains('"heightMm":null'));
  });

  test('non-sheet templates reject a nullable physical height', () {
    final json =
        jsonDecode(PrintTemplateCodec.encode(sample())) as Map<String, Object?>;
    json['heightMm'] = null;
    final decoded = PrintTemplateCodec.decode(jsonEncode(json));
    expect(decoded, isA<PrintTemplateDecodeFailure>());
    expect(
      (decoded as PrintTemplateDecodeFailure).error,
      PrintTemplateDecodeError.invalidValue,
    );
  });

  test('older templates without sheet remain valid', () {
    final json =
        jsonDecode(PrintTemplateCodec.encode(sample())) as Map<String, Object?>;
    json.remove('sheet');
    expect(
      PrintTemplateCodec.decode(jsonEncode(json)),
      isA<PrintTemplateDecoded>(),
    );
  });

  test('decode input above the server limit is out of bounds', () {
    final source = List.filled(
      PrintTemplateLimits.maxDecodeLength + 1,
      'x',
    ).join();
    final decoded = PrintTemplateCodec.decode(source);
    expect(decoded, isA<PrintTemplateDecodeFailure>());
    expect(
      (decoded as PrintTemplateDecodeFailure).error,
      PrintTemplateDecodeError.outOfBounds,
    );
  });

  test('template image assets are bounded by a shared unique-path limit', () {
    final elements = [
      for (var i = 0; i <= PrintTemplateLimits.maxImageAssetsPerTemplate; i++)
        PrintImageElement(
          assetPath: 'templates/$i.png',
          widthMm: 10,
          heightMm: 10,
        ),
    ];
    final value = sample(elements: elements).copyWith(schemaVersion: 2);
    expect(
      PrintTemplateCodec.decode(PrintTemplateCodec.encode(value)),
      isA<PrintTemplateDecodeFailure>(),
    );
  });

  test('unsafe image paths and dimensions are rejected', () {
    final badPath = sample(elements: const [
      PrintImageElement(assetPath: '../outside.png', widthMm: 10, heightMm: 10),
    ]).copyWith(schemaVersion: 2);
    expect(PrintTemplateCodec.decode(PrintTemplateCodec.encode(badPath)), isA<PrintTemplateDecodeFailure>());
    final badSize = sample(elements: const [
      PrintImageElement(assetPath: 'templates/a.png', widthMm: 0, heightMm: 10),
    ]).copyWith(schemaVersion: 2);
    expect(PrintTemplateCodec.decode(PrintTemplateCodec.encode(badSize)), isA<PrintTemplateDecodeFailure>());
  });

  test('copyWith preserves and can clear the optional sheet layout', () {
    final value = PrintTemplate(
      id: 'test.sheet',
      name: 'Test sheet',
      kind: PrintTemplateKind.sheet,
      printerRole: PrinterRole.document,
      widthMm: 210,
      heightMm: 297,
      schemaVersion: 1,
      sheet: const PrintSheetLayout(
        columns: 3,
        rows: 8,
        cellWidthMm: 70,
        cellHeightMm: 37,
      ),
      elements: const [],
    );
    expect(value.copyWith(name: 'Changed').sheet, value.sheet);
    expect(value.copyWith(clearSheet: true).sheet, isNull);
  });
}
