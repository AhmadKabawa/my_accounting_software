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

  test('codec 3 round-trips image sources, divider and nested section', () {
    final template = sample(
      elements: [
        const PrintImageElement(assetPath: 'templates/logo.png', heightMm: 4),
        const PrintImageElement.brandLogo(heightMm: 5),
        const PrintDividerElement(thicknessMm: 0.5),
        PrintSectionElement(
          title: 'Materials',
          children: const [PrintTextFieldElement(fieldId: 'materials')],
        ),
      ],
    );
    final decoded = PrintTemplateCodec.decode(
      PrintTemplateCodec.encode(template),
    );
    expect((decoded as PrintTemplateDecoded).template, template);
    expect(template.assetPaths, ['templates/logo.png']);
    final envelope =
        jsonDecode(PrintTemplateCodec.encode(template)) as Map<String, Object?>;
    final elements = envelope['elements'] as List;
    for (final version in [1, 2]) {
      for (final element in elements) {
        final invalid = {
          ...envelope,
          'codecVersion': version,
          'elements': [element],
        };
        expect(
          PrintTemplateCodec.decode(jsonEncode(invalid)),
          isA<PrintTemplateDecodeFailure>(),
        );
      }
    }
  });

  test('rejects tag prefixes and too many nested elements', () {
    for (final section in [
      PrintSectionElement(title: '<SVG', children: const []),
      PrintSectionElement(
        title: 'Parts',
        children: List.filled(
          PrintTemplateLimits.maxElements,
          const PrintDividerElement(),
        ),
      ),
    ]) {
      expect(
        PrintTemplateCodec.decode(
          PrintTemplateCodec.encode(sample(elements: [section])),
        ),
        isA<PrintTemplateDecodeFailure>(),
      );
    }
  });

  test('template JSON round-trips', () {
    final decoded = PrintTemplateCodec.decode(
      PrintTemplateCodec.encode(sample()),
    );
    expect(decoded, isA<PrintTemplateDecoded>());
    expect((decoded as PrintTemplateDecoded).template, sample());
  });

  test('version 1 templates migrate to version 3 on decode and encode', () {
    final legacy =
        jsonDecode(PrintTemplateCodec.encode(sample())) as Map<String, Object?>;
    legacy.remove('codecVersion');
    legacy['schemaVersion'] = 1;
    legacy.remove('backgroundAssetPath');
    final decoded = PrintTemplateCodec.decode(jsonEncode(legacy));
    expect(decoded, isA<PrintTemplateDecoded>());
    final migrated = (decoded as PrintTemplateDecoded).template;
    expect(migrated.schemaVersion, 1);
    expect(jsonDecode(PrintTemplateCodec.encode(migrated))['codecVersion'], 3);
  });

  test('reads codec 2 with an implicit asset image source', () {
    final value = sample(
      elements: const [
        PrintImageElement(
          assetPath: 'templates/labels/logo.webp',
          widthMm: 12,
          heightMm: 8,
          fit: PrintImageFit.cover,
        ),
      ],
    ).copyWith(backgroundAssetPath: 'templates/backgrounds/paper.png');
    final v2 =
        jsonDecode(PrintTemplateCodec.encode(value)) as Map<String, Object?>;
    v2['codecVersion'] = 2;
    ((v2['elements'] as List).single as Map).remove('source');
    final decoded = PrintTemplateCodec.decode(jsonEncode(v2));
    expect(decoded, isA<PrintTemplateDecoded>());
    final migrated = (decoded as PrintTemplateDecoded).template;
    expect(migrated.backgroundAssetPath, 'templates/backgrounds/paper.png');
    expect(migrated.elements.single, value.elements.single);
  });

  test('image asset paths reject traversal and remote URLs', () {
    for (final path in [
      '../secret.png',
      '/absolute/logo.png',
      'https://host/logo.png',
      r'images\logo.png',
    ]) {
      final value = sample(
        elements: [PrintImageElement(assetPath: path, heightMm: 8)],
      );
      expect(
        PrintTemplateCodec.decode(PrintTemplateCodec.encode(value)),
        isA<PrintTemplateDecodeFailure>(),
        reason: path,
      );
    }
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
    json['codecVersion'] = 999;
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

  test('page heights use the 2000 mm page-specific upper bound', () {
    final tall = sample().copyWith(heightMm: 1500);
    expect(
      PrintTemplateCodec.decode(PrintTemplateCodec.encode(tall)),
      isA<PrintTemplateDecoded>(),
    );

    final tooTall = sample().copyWith(heightMm: 2001);
    expect(
      PrintTemplateCodec.decode(PrintTemplateCodec.encode(tooTall)),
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
