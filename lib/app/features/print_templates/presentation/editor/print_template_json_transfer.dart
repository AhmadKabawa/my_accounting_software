import 'dart:convert';

import 'package:accounting_software/app/core/platform/print/print.dart';

enum PrintTemplateTransferError {
  fileTooLarge,
  malformedJson,
  invalidEnvelope,
  unsupportedFormatVersion,
  unsupportedCodecVersion,
  excessiveComplexity,
  unsafeContent,
  invalidDefinition,
}

sealed class PrintTemplateImportResult {
  const PrintTemplateImportResult();
}

final class PrintTemplateImportReady extends PrintTemplateImportResult {
  const PrintTemplateImportReady({
    required this.template,
    required this.codecVersion,
  });

  final PrintTemplate template;
  final int codecVersion;
}

final class PrintTemplateImportRejected extends PrintTemplateImportResult {
  const PrintTemplateImportRejected(this.error);

  final PrintTemplateTransferError error;
}

/// Portable JSON transfer. The codec remains the only template validator.
abstract final class PrintTemplateJsonTransfer {
  static const formatName = 'vaude.print-template';
  static const formatVersion = 1;
  static const maxFileBytes = 256 * 1024;
  static const maxJsonDepth = 12;
  static const maxJsonValues = 1500;

  static String exportTemplate(PrintTemplate template) {
    final encoded = jsonDecode(PrintTemplateCodec.encode(template))
        as Map<String, Object?>;
    encoded.remove('id');
    encoded.remove('name');
    encoded.remove('kind');
    final envelope = <String, Object?>{
      'formatName': formatName,
      'formatVersion': formatVersion,
      'codecVersion': PrintTemplateLimits.currentSchemaVersion,
      'name': template.name,
      'kind': template.kind.name,
      'definition': encoded,
    };
    return const JsonEncoder.withIndent('  ').convert(envelope);
  }

  static String fileName(String name) {
    final safe = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return '${safe.isEmpty ? 'print-template' : safe}.json';
  }

  static PrintTemplateImportResult importJson(String source) {
    if (utf8.encode(source).length > maxFileBytes) {
      return const PrintTemplateImportRejected(
        PrintTemplateTransferError.fileTooLarge,
      );
    }

    Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException {
      return const PrintTemplateImportRejected(
        PrintTemplateTransferError.malformedJson,
      );
    }

    try {
      _checkComplexity(decoded);
      if (_containsUnsafeString(decoded)) {
        return const PrintTemplateImportRejected(
          PrintTemplateTransferError.unsafeContent,
        );
      }
      if (decoded is! Map) {
        return const PrintTemplateImportRejected(
          PrintTemplateTransferError.invalidEnvelope,
        );
      }
      final envelope = Map<String, Object?>.from(decoded);
      const envelopeKeys = {
        'formatName',
        'formatVersion',
        'codecVersion',
        'name',
        'kind',
        'definition',
      };
      if (envelope.keys.any((key) => !envelopeKeys.contains(key)) ||
          envelopeKeys.any((key) => !envelope.containsKey(key)) ||
          envelope['formatName'] != formatName ||
          envelope['formatVersion'] is! int) {
        return const PrintTemplateImportRejected(
          PrintTemplateTransferError.invalidEnvelope,
        );
      }
      final formatVersion = envelope['formatVersion'] as int;
      if (formatVersion > formatVersionSupported) {
        return const PrintTemplateImportRejected(
          PrintTemplateTransferError.unsupportedFormatVersion,
        );
      }
      if (formatVersion < 1) {
        return const PrintTemplateImportRejected(
          PrintTemplateTransferError.invalidEnvelope,
        );
      }

      final codecVersion = envelope['codecVersion'];
      if (codecVersion is! int || codecVersion < 1) {
        return const PrintTemplateImportRejected(
          PrintTemplateTransferError.invalidEnvelope,
        );
      }
      if (codecVersion > PrintTemplateLimits.currentSchemaVersion) {
        return const PrintTemplateImportRejected(
          PrintTemplateTransferError.unsupportedCodecVersion,
        );
      }

      final name = envelope['name'];
      final kind = envelope['kind'];
      final definition = envelope['definition'];
      if (name is! String ||
          name.trim().isEmpty ||
          name.length > PrintTemplateLimits.maxNameLength ||
          kind is! String ||
          !PrintTemplateKind.values.any((value) => value.name == kind) ||
          definition is! Map) {
        return const PrintTemplateImportRejected(
          PrintTemplateTransferError.invalidEnvelope,
        );
      }
      final definitionMap = Map<String, Object?>.from(definition);
      if (definitionMap.containsKey('id') ||
          definitionMap.containsKey('name') ||
          definitionMap.containsKey('kind') ||
          definitionMap.containsKey('created_at') ||
          definitionMap.containsKey('updated_at') ||
          definitionMap.containsKey('created_by')) {
        return const PrintTemplateImportRejected(
          PrintTemplateTransferError.invalidEnvelope,
        );
      }

      final width = definitionMap['widthMm'];
      final height = definitionMap['heightMm'];
      if (width is! num ||
          !width.isFinite ||
          width <= 0 ||
          width > 1000 ||
          (height != null &&
              (height is! num ||
                  !height.isFinite ||
                  height <= 0 ||
                  height > 2000))) {
        return const PrintTemplateImportRejected(
          PrintTemplateTransferError.invalidDefinition,
        );
      }

      final codecPayload = <String, Object?>{
        ...definitionMap,
        'codecVersion': codecVersion,
        'id': 'import-draft',
        'name': name.trim(),
        'kind': kind,
      };
      final result = PrintTemplateCodec.decode(jsonEncode(codecPayload));
      if (result is! PrintTemplateDecoded) {
        return const PrintTemplateImportRejected(
          PrintTemplateTransferError.invalidDefinition,
        );
      }
      return PrintTemplateImportReady(
        template: result.template,
        codecVersion: codecVersion,
      );
    } on _ComplexJson {
      return const PrintTemplateImportRejected(
        PrintTemplateTransferError.excessiveComplexity,
      );
    } on Object {
      return const PrintTemplateImportRejected(
        PrintTemplateTransferError.invalidEnvelope,
      );
    }
  }

  static const int formatVersionSupported = 1;

  static String suggestedUniqueName(
    String name,
    Iterable<String> existingNames,
  ) {
    final existing = existingNames.map((value) => value.trim().toLowerCase()).toSet();
    if (!existing.contains(name.trim().toLowerCase())) return name.trim();
    var suffix = 2;
    while (existing.contains('${name.trim()} ($suffix)'.toLowerCase())) {
      suffix++;
    }
    return '${name.trim()} ($suffix)';
  }

  static Set<String> missingAssetKeys(
    PrintTemplate template,
    Set<String> existingKeys,
  ) {
    final referenced = <String>{};
    void collect(PrintTemplateElement element) {
      switch (element) {
        case PrintImageElement(:final assetPath):
          referenced.add(assetPath);
          break;
        case PrintTwoColumnRowElement(:final left, :final right):
          collect(left);
          collect(right);
          break;
        default:
          break;
      }
    }

    for (final element in template.elements) {
      collect(element);
    }
    final background = template.backgroundAssetPath;
    if (background != null) referenced.add(background);
    return Set.unmodifiable(referenced.difference(existingKeys));
  }

  static void _checkComplexity(Object? value) {
    var count = 0;
    void visit(Object? node, int depth) {
      count++;
      if (depth > maxJsonDepth || count > maxJsonValues) {
        throw const _ComplexJson();
      }
      if (node is Map) {
        for (final entry in node.entries) {
          visit(entry.key, depth + 1);
          visit(entry.value, depth + 1);
        }
      } else if (node is List) {
        for (final item in node) {
          visit(item, depth + 1);
        }
      }
    }

    visit(value, 0);
  }

  static bool _containsUnsafeString(Object? value) {
    const scheme = r'\b[a-z][a-z0-9+.-]*:';
    final unsafe = RegExp(
      r'<\s*/?\s*(?:script|html|iframe|object|embed)\b|</?[a-z][^>]*>|' +
          scheme,
      caseSensitive: false,
    );
    if (value is String) return unsafe.hasMatch(value);
    if (value is Map) {
      return value.entries.any(
        (entry) =>
            _containsUnsafeString(entry.key) ||
            _containsUnsafeString(entry.value),
      );
    }
    if (value is List) {
      return value.any(_containsUnsafeString);
    }
    return false;
  }
}

final class _ComplexJson implements Exception {
  const _ComplexJson();
}
