import 'dart:convert';

import '../device/printer_role.dart';
import '../label/barcode_symbology.dart';
import 'print_template.dart';
import 'print_template_limits.dart';

enum PrintTemplateDecodeError {
  malformedJson,
  invalidShape,
  unknownSchemaVersion,
  unknownField,
  unsafeContent,
  outOfBounds,
  invalidValue,
}

sealed class PrintTemplateDecodeResult {
  const PrintTemplateDecodeResult();
}

final class PrintTemplateDecoded extends PrintTemplateDecodeResult {
  const PrintTemplateDecoded(this.template);

  final PrintTemplate template;
}

final class PrintTemplateDecodeFailure extends PrintTemplateDecodeResult {
  const PrintTemplateDecodeFailure(this.error);

  final PrintTemplateDecodeError error;
}

abstract final class PrintTemplateCodec {
  static String encode(PrintTemplate template) {
    if (template.schemaVersion < 1 ||
        template.schemaVersion > PrintTemplateLimits.maxSchemaVersion ||
        ((template.background != null || _hasImageElement(template.elements)) &&
            template.schemaVersion < 2)) {
      throw const FormatException('Template requires a supported codec version.');
    }
    return jsonEncode(_templateToJson(template));
  }

  static bool _hasImageElement(Iterable<PrintTemplateElement> elements) =>
      elements.any((element) =>
          element is PrintImageElement ||
          (element is PrintTwoColumnRowElement &&
              _hasImageElement([element.left, element.right])));

  /// Explicitly migrates a valid v1 definition without changing its content.
  static PrintTemplateDecodeResult migrateToCurrent(String source) {
    final decoded = decode(source);
    if (decoded is! PrintTemplateDecoded) return decoded;
    return PrintTemplateDecoded(
      decoded.template.copyWith(
        schemaVersion: PrintTemplateLimits.currentSchemaVersion,
      ),
    );
  }

  static PrintTemplateDecodeResult decode(String source) {
    if (source.length > PrintTemplateLimits.maxDecodeLength) {
      return const PrintTemplateDecodeFailure(
        PrintTemplateDecodeError.outOfBounds,
      );
    }

    Object? value;
    try {
      value = jsonDecode(source);
    } on FormatException {
      return const PrintTemplateDecodeFailure(
        PrintTemplateDecodeError.malformedJson,
      );
    }

    try {
      if (value is! Map) throw const FormatException();
      final root = _map(value);
      _keys(
        root,
        {
          'schemaVersion',
          'id',
          'name',
          'kind',
          'printerRole',
          'widthMm',
          'heightMm',
          'margins',
          'elements',
          'sheet',
          'background',
        },
        required: {
          'schemaVersion',
          'id',
          'name',
          'kind',
          'printerRole',
          'widthMm',
          'heightMm',
          'margins',
          'elements',
        },
      );

      final version = _int(root['schemaVersion']);
      if (version < 1 || version > PrintTemplateLimits.maxSchemaVersion) {
        return const PrintTemplateDecodeFailure(
          PrintTemplateDecodeError.unknownSchemaVersion,
        );
      }

      final elementsRaw = root['elements'];
      if (elementsRaw is! List ||
          elementsRaw.length > PrintTemplateLimits.maxElements) {
        return const PrintTemplateDecodeFailure(
          PrintTemplateDecodeError.outOfBounds,
        );
      }

      final margins = _map(root['margins']);
      _keys(margins, {'topMm', 'rightMm', 'bottomMm', 'leftMm'});
      final template = PrintTemplate(
        id: _string(root['id'], PrintTemplateLimits.maxIdLength),
        name: _string(root['name'], PrintTemplateLimits.maxNameLength),
        kind: PrintTemplateKind.values.byName(
          _string(root['kind'], PrintTemplateLimits.maxEnumNameLength),
        ),
        printerRole: PrinterRole.values.byName(
          _string(root['printerRole'], PrintTemplateLimits.maxEnumNameLength),
        ),
        widthMm: _number(root['widthMm']),
        heightMm: _numberOrNull(root['heightMm']),
        schemaVersion: version,
        margins: PrintMargins(
          topMm: _number(margins['topMm']),
          rightMm: _number(margins['rightMm']),
          bottomMm: _number(margins['bottomMm']),
          leftMm: _number(margins['leftMm']),
        ),
        elements: elementsRaw
            .map((element) => _element(_map(element), schemaVersion: version))
            .toList(growable: false),
        sheet: root['sheet'] == null ? null : _sheet(_map(root['sheet'])),
        background: root['background'] == null
            ? null
            : _background(_map(root['background']), schemaVersion: version),
      );
      _validate(template);
      return PrintTemplateDecoded(template);
    } on _UnknownField {
      return const PrintTemplateDecodeFailure(
        PrintTemplateDecodeError.unknownField,
      );
    } on _UnsafeTemplate {
      return const PrintTemplateDecodeFailure(
        PrintTemplateDecodeError.unsafeContent,
      );
    } on FormatException {
      return const PrintTemplateDecodeFailure(
        PrintTemplateDecodeError.invalidValue,
      );
    } on Object {
      return const PrintTemplateDecodeFailure(
        PrintTemplateDecodeError.invalidShape,
      );
    }
  }

  static Map<String, Object?> _templateToJson(PrintTemplate template) => {
    'schemaVersion': template.schemaVersion,
    'id': template.id,
    'name': template.name,
    'kind': template.kind.name,
    'printerRole': template.printerRole.name,
    'widthMm': template.widthMm,
    'heightMm': template.heightMm,
    'margins': {
      'topMm': template.margins.topMm,
      'rightMm': template.margins.rightMm,
      'bottomMm': template.margins.bottomMm,
      'leftMm': template.margins.leftMm,
    },
    'elements': template.elements.map(_elementToJson).toList(growable: false),
    if (template.sheet != null) 'sheet': _sheetToJson(template.sheet!),
    if (template.background != null)
      'background': _backgroundToJson(template.background!),
  };

  static Map<String, Object?> _backgroundToJson(
    PrintTemplateBackground background,
  ) => {
    'assetPath': background.assetPath,
    'fit': background.fit.name,
  };

  static PrintTemplateBackground _background(
    Map<String, Object?> map, {
    required int schemaVersion,
  }) {
    if (schemaVersion < 2) throw const FormatException();
    _keys(map, {'assetPath', 'fit'});
    return PrintTemplateBackground(
      assetPath: _string(map['assetPath'], PrintTemplateLimits.maxImageAssetPathLength),
      fit: PrintImageFit.values.byName(
        _string(map['fit'], PrintTemplateLimits.maxEnumNameLength),
      ),
    );
  }

  static Map<String, Object?> _sheetToJson(PrintSheetLayout sheet) => {
    'columns': sheet.columns,
    'rows': sheet.rows,
    'cellWidthMm': sheet.cellWidthMm,
    'cellHeightMm': sheet.cellHeightMm,
    'gapXMm': sheet.gapXMm,
    'gapYMm': sheet.gapYMm,
    if (sheet.paddingMm != 1) 'paddingMm': sheet.paddingMm,
  };

  static PrintSheetLayout _sheet(Map<String, Object?> map) {
    _keys(
      map,
      {
        'columns',
        'rows',
        'cellWidthMm',
        'cellHeightMm',
        'gapXMm',
        'gapYMm',
        'paddingMm',
      },
      required: {'columns', 'rows', 'cellWidthMm', 'cellHeightMm'},
    );
    return PrintSheetLayout(
      columns: _int(map['columns']),
      rows: _int(map['rows']),
      cellWidthMm: _number(map['cellWidthMm']),
      cellHeightMm: _number(map['cellHeightMm']),
      gapXMm: map.containsKey('gapXMm') ? _number(map['gapXMm']) : 0,
      paddingMm: map.containsKey('paddingMm') ? _number(map['paddingMm']) : 1,
      gapYMm: map.containsKey('gapYMm') ? _number(map['gapYMm']) : 0,
    );
  }

  static Map<String, Object?> _elementToJson(PrintTemplateElement element) {
    if (element is PrintTextFieldElement) {
      return {
        'type': 'field',
        'fieldId': element.fieldId,
        'caption': element.caption,
        'fontSizePt': element.fontSizePt,
        'bold': element.bold,
        'alignment': element.alignment.name,
        'priority': element.priority,
        'visible': element.visible,
      };
    }
    if (element is PrintStaticTextElement) {
      return {
        'type': 'static',
        'text': element.text,
        'fontSizePt': element.fontSizePt,
        'bold': element.bold,
        'alignment': element.alignment.name,
      };
    }
    if (element is PrintBarcodeElement) {
      return {
        'type': 'barcode',
        'fieldId': element.fieldId,
        'symbology': element.symbology.name,
        'showValue': element.showValue,
        'heightMm': element.heightMm,
      };
    }
    if (element is PrintImageElement) {
      return {
        'type': 'image',
        'assetPath': element.assetPath,
        'widthMm': element.widthMm,
        'heightMm': element.heightMm,
        'fit': element.fit.name,
        'priority': element.priority,
        'visible': element.visible,
      };
    }
    if (element is PrintTwoColumnRowElement) {
      return {
        'type': 'row',
        'left': _elementToJson(element.left),
        'right': _elementToJson(element.right),
        'leftRatio': element.leftRatio,
        'rightRatio': element.rightRatio,
      };
    }
    throw const FormatException('Unknown template element');
  }

  static PrintTemplateElement _element(
    Map<String, Object?> map, {
    int depth = 0,
    required int schemaVersion,
  }) {
    if (depth > PrintTemplateLimits.maxElements) {
      throw const FormatException();
    }

    final type = _string(map['type'], PrintTemplateLimits.maxElementTypeLength);
    switch (type) {
      case 'field':
        _keys(
          map,
          {
            'type',
            'fieldId',
            'caption',
            'fontSizePt',
            'bold',
            'alignment',
            'priority',
            'visible',
          },
          required: {
            'type',
            'fieldId',
            'fontSizePt',
            'bold',
            'alignment',
            'priority',
            'visible',
          },
        );
        final caption = map['caption'];
        if (caption != null && caption is! String) {
          throw const FormatException();
        }
        return PrintTextFieldElement(
          fieldId: _string(
            map['fieldId'],
            PrintTemplateLimits.maxFieldIdLength,
          ),
          caption: caption as String?,
          fontSizePt: _int(map['fontSizePt']),
          bold: _bool(map['bold']),
          alignment: PrintTextAlignment.values.byName(
            _string(map['alignment'], PrintTemplateLimits.maxEnumNameLength),
          ),
          priority: _int(map['priority']),
          visible: _bool(map['visible']),
        );
      case 'static':
        _keys(map, {'type', 'text', 'fontSizePt', 'bold', 'alignment'});
        return PrintStaticTextElement(
          _string(map['text'], PrintTemplateLimits.maxTextLength),
          fontSizePt: _int(map['fontSizePt']),
          bold: _bool(map['bold']),
          alignment: PrintTextAlignment.values.byName(
            _string(map['alignment'], PrintTemplateLimits.maxEnumNameLength),
          ),
        );
      case 'barcode':
        _keys(map, {'type', 'fieldId', 'symbology', 'showValue', 'heightMm'});
        return PrintBarcodeElement(
          fieldId: _string(
            map['fieldId'],
            PrintTemplateLimits.maxFieldIdLength,
          ),
          symbology: BarcodeSymbology.values.byName(
            _string(map['symbology'], PrintTemplateLimits.maxEnumNameLength),
          ),
          showValue: _bool(map['showValue']),
          heightMm: _number(map['heightMm']),
        );
      case 'image':
        if (schemaVersion < 2) throw const FormatException();
        _keys(
          map,
          {'type', 'assetPath', 'widthMm', 'heightMm', 'fit', 'priority', 'visible'},
        );
        return PrintImageElement(
          assetPath: _string(map['assetPath'], PrintTemplateLimits.maxImageAssetPathLength),
          widthMm: _number(map['widthMm']),
          heightMm: _number(map['heightMm']),
          fit: PrintImageFit.values.byName(
            _string(map['fit'], PrintTemplateLimits.maxEnumNameLength),
          ),
          priority: _int(map['priority']),
          visible: _bool(map['visible']),
        );
      case 'row':
        _keys(map, {'type', 'left', 'right', 'leftRatio', 'rightRatio'});
        return PrintTwoColumnRowElement(
          left: _element(_map(map['left']), depth: depth + 1, schemaVersion: schemaVersion),
          right: _element(_map(map['right']), depth: depth + 1, schemaVersion: schemaVersion),
          leftRatio: _int(map['leftRatio']),
          rightRatio: _int(map['rightRatio']),
        );
      default:
        throw const FormatException('Unknown element type');
    }
  }

  static void _validate(PrintTemplate template) {
    if (template.id.isEmpty ||
        template.name.isEmpty ||
        template.name.length > PrintTemplateLimits.maxNameLength) {
      throw const FormatException();
    }
    if (_unsafe(template.name)) throw const _UnsafeTemplate();

    final dimensions = [
      template.widthMm,
      if (template.heightMm != null) template.heightMm!,
      template.margins.topMm,
      template.margins.rightMm,
      template.margins.bottomMm,
      template.margins.leftMm,
    ];
    for (final dimension in dimensions) {
      if (!dimension.isFinite ||
          dimension < 0 ||
          dimension > PrintTemplateLimits.maxDimensionMm) {
        throw const FormatException();
      }
    }
    final effectiveHeight = template.resolvedHeightMm;
    if ((template.kind != PrintTemplateKind.sheet &&
            template.heightMm == null) ||
        (effectiveHeight != null &&
            (effectiveHeight < PrintTemplateLimits.minDimensionMm ||
                effectiveHeight > PrintTemplateLimits.maxDimensionMm)) ||
        template.widthMm < PrintTemplateLimits.minDimensionMm ||
        template.margins.leftMm + template.margins.rightMm >=
            template.widthMm ||
        (effectiveHeight != null &&
            template.margins.topMm + template.margins.bottomMm >=
                effectiveHeight)) {
      throw const FormatException();
    }
    if (template.elements.length > PrintTemplateLimits.maxElements) {
      throw const FormatException();
    }

    final sheet = template.sheet;
    if (template.kind == PrintTemplateKind.sheet) {
      if (sheet == null ||
          sheet.columns < 1 ||
          sheet.rows < 1 ||
          sheet.cellWidthMm <= 0 ||
          sheet.cellHeightMm <= 0 ||
          !sheet.paddingMm.isFinite ||
          sheet.paddingMm < 0 ||
          (sheet.paddingMm != 1 &&
              (sheet.paddingMm * 2 >= sheet.cellWidthMm ||
                  sheet.paddingMm * 2 >= sheet.cellHeightMm)) ||
          sheet.gapXMm < 0 ||
          sheet.gapYMm < 0 ||
          !sheet.cellWidthMm.isFinite ||
          !sheet.cellHeightMm.isFinite ||
          !sheet.gapXMm.isFinite ||
          !sheet.gapYMm.isFinite) {
        throw const FormatException();
      }
      final gridWidth =
          sheet.columns * sheet.cellWidthMm +
          (sheet.columns - 1) * sheet.gapXMm;
      final gridHeight =
          sheet.rows * sheet.cellHeightMm + (sheet.rows - 1) * sheet.gapYMm;
      if (gridWidth >
              template.widthMm -
                  template.margins.leftMm -
                  template.margins.rightMm ||
          (effectiveHeight == null ||
              gridHeight >
                  effectiveHeight -
                      template.margins.topMm -
                      template.margins.bottomMm)) {
        throw const FormatException();
      }
    } else if (sheet != null) {
      throw const FormatException();
    }

    final imagePaths = <String>{
      if (template.background != null) template.background!.assetPath,
      for (final element in template.elements) ..._imageAssetPaths(element),
    };
    if (imagePaths.length > PrintTemplateLimits.maxImageAssetsPerTemplate) {
      throw const FormatException();
    }
    if (template.background != null) {
      _validateAssetPath(template.background!.assetPath);
      if (template.schemaVersion < 2) throw const FormatException();
    }
    for (final element in template.elements) {
      _validateElement(element);
    }
  }

  static void _validateElement(PrintTemplateElement element, {int depth = 0}) {
    if (depth > PrintTemplateLimits.maxElements) {
      throw const FormatException();
    }
    if (element is PrintTextFieldElement) {
      if (element.fieldId.isEmpty ||
          element.fontSizePt < PrintTemplateLimits.minFontSizePt ||
          element.fontSizePt > PrintTemplateLimits.maxFontSizePt ||
          element.priority < 0 ||
          (element.caption?.length ?? 0) > PrintTemplateLimits.maxTextLength) {
        throw const FormatException();
      }
      final caption = element.caption;
      if (caption != null && _unsafe(caption)) {
        throw const _UnsafeTemplate();
      }
    } else if (element is PrintStaticTextElement) {
      if (element.text.length > PrintTemplateLimits.maxTextLength ||
          element.fontSizePt < PrintTemplateLimits.minFontSizePt ||
          element.fontSizePt > PrintTemplateLimits.maxFontSizePt) {
        throw const FormatException();
      }
      if (_unsafe(element.text)) throw const _UnsafeTemplate();
    } else if (element is PrintBarcodeElement) {
      if (element.fieldId.isEmpty ||
          !element.heightMm.isFinite ||
          element.heightMm <= 0 ||
          element.heightMm > PrintTemplateLimits.maxDimensionMm) {
        throw const FormatException();
      }
    } else if (element is PrintImageElement) {
      _validateAssetPath(element.assetPath);
      if (!element.widthMm.isFinite ||
          !element.heightMm.isFinite ||
          element.widthMm < PrintTemplateLimits.minDimensionMm ||
          element.heightMm < PrintTemplateLimits.minDimensionMm ||
          element.widthMm > PrintTemplateLimits.maxDimensionMm ||
          element.heightMm > PrintTemplateLimits.maxDimensionMm ||
          element.priority < 0) {
        throw const FormatException();
      }
    } else if (element is PrintTwoColumnRowElement) {
      if (element.leftRatio < 1 || element.rightRatio < 1) {
        throw const FormatException();
      }
      _validateElement(element.left, depth: depth + 1);
      _validateElement(element.right, depth: depth + 1);
    }
  }

  static Iterable<String> _imageAssetPaths(PrintTemplateElement element) sync* {
    if (element is PrintImageElement) {
      yield element.assetPath;
    } else if (element is PrintTwoColumnRowElement) {
      yield* _imageAssetPaths(element.left);
      yield* _imageAssetPaths(element.right);
    }
  }

  static void _validateAssetPath(String path) {
    if (path.isEmpty ||
        path.length > PrintTemplateLimits.maxImageAssetPathLength ||
        path.startsWith('/') ||
        path.contains('..') ||
        path.contains('\\') ||
        path.contains('?') ||
        path.contains('#') ||
        path.contains('://') ||
        !RegExp(r'^[A-Za-z0-9._/-]+$').hasMatch(path) ||
        path.split('/').any((part) => part.isEmpty || part == '.')) {
      throw const FormatException();
    }
  }

  static bool _unsafe(String text) =>
      RegExp(r'<[A-Za-z][^>]*>').hasMatch(text) || text.contains('</');

  static Map<String, Object?> _map(Object? value) {
    if (value is! Map) throw const FormatException();
    return Map<String, Object?>.from(value);
  }

  static void _keys(
    Map<String, Object?> map,
    Set<String> allowed, {
    Set<String>? required,
  }) {
    if (map.keys.any((key) => !allowed.contains(key))) {
      throw const _UnknownField();
    }
    final requiredKeys = required ?? allowed;
    if (requiredKeys.any((key) => !map.containsKey(key))) {
      throw const FormatException();
    }
  }

  static String _string(Object? value, int maxLength) {
    if (value is! String || value.length > maxLength) {
      throw const FormatException();
    }
    return value;
  }

  static int _int(Object? value) {
    if (value is! int) throw const FormatException();
    return value;
  }

  static double _number(Object? value) {
    if (value is! num || !value.isFinite) {
      throw const FormatException();
    }
    return value.toDouble();
  }

  static double? _numberOrNull(Object? value) =>
      value == null ? null : _number(value);

  static bool _bool(Object? value) {
    if (value is! bool) throw const FormatException();
    return value;
  }
}

final class _UnknownField implements Exception {
  const _UnknownField();
}

final class _UnsafeTemplate implements Exception {
  const _UnsafeTemplate();
}
).hasMatch(path) ||
        path.split('/').any((part) => part.isEmpty || part == '.')) {
      throw const FormatException();
    }
  }

  static bool _unsafe(String text) =>
      RegExp(r'<[A-Za-z][^>]*>').hasMatch(text) || text.contains('</');

  static Map<String, Object?> _map(Object? value) {
    if (value is! Map) throw const FormatException();
    return Map<String, Object?>.from(value);
  }

  static void _keys(
    Map<String, Object?> map,
    Set<String> allowed, {
    Set<String>? required,
  }) {
    if (map.keys.any((key) => !allowed.contains(key))) {
      throw const _UnknownField();
    }
    final requiredKeys = required ?? allowed;
    if (requiredKeys.any((key) => !map.containsKey(key))) {
      throw const FormatException();
    }
  }

  static String _string(Object? value, int maxLength) {
    if (value is! String || value.length > maxLength) {
      throw const FormatException();
    }
    return value;
  }

  static int _int(Object? value) {
    if (value is! int) throw const FormatException();
    return value;
  }

  static double _number(Object? value) {
    if (value is! num || !value.isFinite) {
      throw const FormatException();
    }
    return value.toDouble();
  }

  static double? _numberOrNull(Object? value) =>
      value == null ? null : _number(value);

  static bool _bool(Object? value) {
    if (value is! bool) throw const FormatException();
    return value;
  }
}

final class _UnknownField implements Exception {
  const _UnknownField();
}

final class _UnsafeTemplate implements Exception {
  const _UnsafeTemplate();
}
