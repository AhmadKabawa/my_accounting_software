import 'dart:convert';
import 'dart:io';

import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/print_templates/presentation/editor/print_template_json_transfer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final fixture = File(
    'test/fixtures/print_templates/valid_template_v1.json',
  ).readAsStringSync();

  test('the documented JSON example imports', () {
    final docs = File('docs/printing/TEMPLATE_JSON.md').readAsStringSync();
    final example = docs.split('```json').last.split('```').first;
    expect(
      PrintTemplateJsonTransfer.importJson(example),
      isA<PrintTemplateImportReady>(),
    );
  });

  test('import reports the path of a missing element property', () {
    final json = jsonDecode(fixture) as Map<String, Object?>;
    final definition = json['definition'] as Map<String, Object?>;
    definition['elements'] = [
      {'type': 'static', 'text': 'Test', 'bold': false, 'alignment': 'center'},
    ];
    final result =
        PrintTemplateJsonTransfer.importJson(jsonEncode(json))
            as PrintTemplateImportRejected;
    expect(result.definitionError?.path, 'elements[0].fontSizePt');
    expect(result.definitionError?.requiredField, isTrue);
  });

  test('valid fixture imports and reports missing image keys', () {
    final result = PrintTemplateJsonTransfer.importJson(fixture);
    expect(result, isA<PrintTemplateImportReady>());
    final ready = result as PrintTemplateImportReady;
    expect(ready.template.name, 'Fixture label');
    expect(PrintTemplateJsonTransfer.missingAssetKeys(ready.template, {}), {
      'logos/missing.webp',
    });
  });

  test('input above 256 KiB is rejected before parsing', () {
    final result = PrintTemplateJsonTransfer.importJson(
      List.filled(PrintTemplateJsonTransfer.maxFileBytes + 1, ' ').join(),
    );
    expect(result, isA<PrintTemplateImportRejected>());
    expect(
      (result as PrintTemplateImportRejected).error,
      PrintTemplateTransferError.fileTooLarge,
    );
  });

  test('malformed JSON is rejected', () {
    final result = PrintTemplateJsonTransfer.importJson('{broken');
    expect(result, isA<PrintTemplateImportRejected>());
    expect(
      (result as PrintTemplateImportRejected).error,
      PrintTemplateTransferError.malformedJson,
    );
  });

  test('unknown envelope keys are rejected', () {
    final json = jsonDecode(fixture) as Map<String, Object?>;
    json['unexpected'] = true;
    final result = PrintTemplateJsonTransfer.importJson(jsonEncode(json));
    expect(result, isA<PrintTemplateImportRejected>());
  });

  test('ordinary colon labels are accepted but URI schemes are rejected', () {
    final json = jsonDecode(fixture) as Map<String, Object?>;
    final definition = json['definition'] as Map<String, Object?>;
    final elements = definition['elements'] as List<Object?>;
    (elements.first as Map<String, Object?>)['text'] = 'SKU: 12345';
    expect(
      PrintTemplateJsonTransfer.importJson(jsonEncode(json)),
      isA<PrintTemplateImportReady>(),
    );

    (elements.first as Map<String, Object?>)['text'] =
        'mailto:help@example.test';
    final rejected = PrintTemplateJsonTransfer.importJson(jsonEncode(json));
    expect(rejected, isA<PrintTemplateImportRejected>());
    expect(
      (rejected as PrintTemplateImportRejected).error,
      PrintTemplateTransferError.unsafeContent,
    );
  });

  test('HTML and script content are rejected before codec validation', () {
    final json = jsonDecode(fixture) as Map<String, Object?>;
    final definition = json['definition'] as Map<String, Object?>;
    final elements = definition['elements'] as List<Object?>;
    (elements.first as Map<String, Object?>)['text'] =
        '<script>alert(1)</script>';
    final result = PrintTemplateJsonTransfer.importJson(jsonEncode(json));
    expect(result, isA<PrintTemplateImportRejected>());
    expect(
      (result as PrintTemplateImportRejected).error,
      PrintTemplateTransferError.unsafeContent,
    );
  });

  test('absolute and traversal image paths are rejected', () {
    for (final path in [
      '../private/logo.png',
      '/private/logo.png',
      r'logos\logo.png',
      'https://example.test/logo.png',
    ]) {
      final json = jsonDecode(fixture) as Map<String, Object?>;
      final definition = json['definition'] as Map<String, Object?>;
      final elements = definition['elements'] as List<Object?>;
      (elements[1] as Map<String, Object?>)['assetPath'] = path;
      expect(
        PrintTemplateJsonTransfer.importJson(jsonEncode(json)),
        isA<PrintTemplateImportRejected>(),
        reason: path,
      );
    }
  });

  test('newer format versions and unknown definition keys are rejected', () {
    final newer = jsonDecode(fixture) as Map<String, Object?>;
    newer['formatVersion'] = 2;
    final newerResult = PrintTemplateJsonTransfer.importJson(jsonEncode(newer));
    expect(newerResult, isA<PrintTemplateImportRejected>());
    expect(
      (newerResult as PrintTemplateImportRejected).error,
      PrintTemplateTransferError.unsupportedFormatVersion,
    );

    final unknown = jsonDecode(fixture) as Map<String, Object?>;
    (unknown['definition'] as Map<String, Object?>)['database_id'] = 99;
    expect(
      PrintTemplateJsonTransfer.importJson(jsonEncode(unknown)),
      isA<PrintTemplateImportRejected>(),
    );
  });

  test('newer codec versions are rejected explicitly', () {
    final json = jsonDecode(fixture) as Map<String, Object?>;
    json['codecVersion'] = PrintTemplateLimits.currentSchemaVersion + 1;
    final result = PrintTemplateJsonTransfer.importJson(jsonEncode(json));
    expect(result, isA<PrintTemplateImportRejected>());
    expect(
      (result as PrintTemplateImportRejected).error,
      PrintTemplateTransferError.unsupportedCodecVersion,
    );
  });

  test('v1 codec definitions migrate through the shared codec', () {
    final json = jsonDecode(fixture) as Map<String, Object?>;
    json['codecVersion'] = 1;
    final definition = json['definition'] as Map<String, Object?>;
    definition['elements'] = [
      {
        'type': 'static',
        'text': 'Legacy',
        'fontSizePt': 10,
        'bold': false,
        'alignment': 'center',
      },
    ];
    final result = PrintTemplateJsonTransfer.importJson(jsonEncode(json));
    expect(result, isA<PrintTemplateImportReady>());
    expect((result as PrintTemplateImportReady).codecVersion, 1);
  });

  test('round trip is equivalent and export excludes identity metadata', () {
    final imported =
        PrintTemplateJsonTransfer.importJson(fixture)
            as PrintTemplateImportReady;
    final exported = PrintTemplateJsonTransfer.exportTemplate(
      imported.template,
    );
    final json = jsonDecode(exported) as Map<String, Object?>;
    expect(json.keys.toSet(), {
      'formatName',
      'formatVersion',
      'codecVersion',
      'name',
      'kind',
      'definition',
    });
    final definition = json['definition'] as Map<String, Object?>;
    expect(definition.containsKey('id'), isFalse);
    expect(definition.containsKey('codecVersion'), isFalse);
    expect(definition.containsKey('schemaVersion'), isFalse);
    expect(definition.containsKey('created_at'), isFalse);
    expect(definition.containsKey('updated_at'), isFalse);
    expect(definition.containsKey('created_by'), isFalse);
    expect(definition.containsKey('db_id'), isFalse);
    final second =
        PrintTemplateJsonTransfer.importJson(exported)
            as PrintTemplateImportReady;
    expect(second.template, imported.template);
  });

  test('filename is safe ASCII and collision suggestion is explicit', () {
    expect(PrintTemplateJsonTransfer.fileName('قالب / 50×30'), '50-30.json');
    expect(
      PrintTemplateJsonTransfer.suggestedUniqueName('Invoice', [
        'invoice',
        'Invoice (2)',
      ]),
      'Invoice (3)',
    );
  });

  test('excessive recursive JSON depth is rejected', () {
    var value = 'null';
    for (var i = 0; i < PrintTemplateJsonTransfer.maxJsonDepth + 2; i++) {
      value = '[$value]';
    }
    final result = PrintTemplateJsonTransfer.importJson(value);
    expect(result, isA<PrintTemplateImportRejected>());
    expect(
      (result as PrintTemplateImportRejected).error,
      PrintTemplateTransferError.excessiveComplexity,
    );
  });
}
