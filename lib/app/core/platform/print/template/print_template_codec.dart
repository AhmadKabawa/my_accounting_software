import 'dart:convert';

import '../device/printer_role.dart';
import '../label/barcode_symbology.dart';
import 'print_template.dart';
import 'print_image_asset_loader.dart';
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
  const PrintTemplateDecodeFailure(
    this.error, {
    this.path,
    this.requiredField = false,
  });

  final PrintTemplateDecodeError error;
  final String? path;
  final bool requiredField;
}

abstract final class PrintTemplateCodec {
  static String encode(PrintTemplate template) =>
      jsonEncode(_templateToJson(template));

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
          'codecVersion',
          'id',
          'name',
          'kind',
          'printerRole',
          'widthMm',
          'heightMm',
          'margins',
          'elements',
          'sheet',
          'backgroundAssetPath',
        },
        required: {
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

      if (!root.containsKey('codecVersion') &&
          !root.containsKey('schemaVersion')) {
        throw const FormatException();
      }
      final version = _int(root['codecVersion'] ?? root['schemaVersion']);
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
        schemaVersion: root.containsKey('codecVersion')
            ? _int(root['schemaVersion'] ?? 1)
            : 1,
        margins: PrintMargins(
          topMm: _number(margins['topMm']),
          rightMm: _number(margins['rightMm']),
          bottomMm: _number(margins['bottomMm']),
          leftMm: _number(margins['leftMm']),
        ),
        elements: [
          for (final (index, element) in elementsRaw.indexed)
            _decodeElement(element, version: version, path: 'elements[$index]'),
        ],
        sheet: root['sheet'] == null ? null : _sheet(_map(root['sheet'])),
        backgroundAssetPath: root['backgroundAssetPath'] == null
            ? null
            : _string(
                root['backgroundAssetPath'],
                PrintTemplateLimits.maxImageAssetPathLength,
              ),
      );
      _validate(template);
      return PrintTemplateDecoded(template);
    } on _TemplateFieldError catch (error) {
      return PrintTemplateDecodeFailure(
        error.kind,
        path: error.path,
        requiredField: error.requiredField,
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
    'codecVersion': PrintTemplateLimits.currentSchemaVersion,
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
    if (template.backgroundAssetPath != null)
      'backgroundAssetPath': template.backgroundAssetPath,
  };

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
        'source': element.source.name,
        if (element.source == PrintImageSource.asset)
          'assetPath': element.assetPath,
        if (element.widthMm != null) 'widthMm': element.widthMm,
        'heightMm': element.heightMm,
        'fit': element.fit.name,
      };
    }
    if (element is PrintDividerElement) {
      return {'type': 'divider', 'thicknessMm': element.thicknessMm};
    }
    if (element is PrintSectionElement) {
      return {
        'type': 'section',
        'title': element.title,
        'children': element.children
            .map(_elementToJson)
            .toList(growable: false),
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

  static PrintTemplateElement _decodeElement(
    Object? element, {
    required int version,
    required String path,
    int depth = 0,
  }) {
    try {
      return _element(
        _map(element),
        version: version,
        depth: depth,
        path: path,
      );
    } on _TemplateFieldError catch (error) {
      // A child decoder has already prefixed the complete path.
      if (error.path.startsWith('elements[')) rethrow;
      throw _TemplateFieldError(
        error.kind,
        '$path.${error.path}',
        requiredField: error.requiredField,
      );
    } on FormatException {
      throw _TemplateFieldError(PrintTemplateDecodeError.invalidValue, path);
    } on ArgumentError {
      throw _TemplateFieldError(PrintTemplateDecodeError.invalidValue, path);
    }
  }

  static PrintTemplateElement _element(
    Map<String, Object?> map, {
    int depth = 0,
    required int version,
    required String path,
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
        if (version < 2) throw const FormatException();
        _keys(
          map,
          {
            'type',
            'assetPath',
            'widthMm',
            'heightMm',
            'fit',
            if (version >= 3) 'source',
          },
          required: {
            'type',
            'heightMm',
            if (version < 3) 'assetPath' else 'source',
          },
        );
        final source = version < 3
            ? PrintImageSource.asset
            : PrintImageSource.values.byName(
                _string(map['source'], PrintTemplateLimits.maxEnumNameLength),
              );
        final width = _numberOrNull(map['widthMm']);
        final height = _number(map['heightMm']);
        final fit = PrintImageFit.values.byName(
          map.containsKey('fit')
              ? _string(map['fit'], PrintTemplateLimits.maxEnumNameLength)
              : 'contain',
        );
        if (source == PrintImageSource.brandLogo) {
          if (map.containsKey('assetPath')) throw const FormatException();
          return PrintImageElement.brandLogo(
            widthMm: width,
            heightMm: height,
            fit: fit,
          );
        }
        return PrintImageElement(
          assetPath: _string(
            map['assetPath'],
            PrintTemplateLimits.maxImageAssetPathLength,
          ),
          widthMm: width,
          heightMm: height,
          fit: fit,
        );
      case 'divider':
        if (version < 3) throw const FormatException();
        _keys(map, {'type', 'thicknessMm'}, required: {'type'});
        return PrintDividerElement(
          thicknessMm: _numberOrNull(map['thicknessMm']) ?? 0.3,
        );
      case 'section':
        if (version < 3) throw const FormatException();
        _keys(map, {'type', 'title', 'children'});
        final children = map['children'];
        if (children is! List ||
            children.length > PrintTemplateLimits.maxElements) {
          throw const FormatException();
        }
        return PrintSectionElement(
          title: _string(map['title'], PrintTemplateLimits.maxTextLength),
          children: [
            for (final (index, child) in children.indexed)
              _decodeElement(
                child,
                version: version,
                depth: depth + 1,
                path: '$path.children[$index]',
              ),
          ],
        );
      case 'row':
        _keys(map, {'type', 'left', 'right', 'leftRatio', 'rightRatio'});
        return PrintTwoColumnRowElement(
          left: _decodeElement(
            map['left'],
            depth: depth + 1,
            version: version,
            path: '$path.left',
          ),
          right: _decodeElement(
            map['right'],
            depth: depth + 1,
            version: version,
            path: '$path.right',
          ),
          leftRatio: _int(map['leftRatio']),
          rightRatio: _int(map['rightRatio']),
        );
      default:
        throw const FormatException('Unknown element type');
    }
  }

  static void _validate(PrintTemplate template) {
    if (template.backgroundAssetPath != null &&
        !PrintImageAssetLoader.isSafeAssetPath(template.backgroundAssetPath!)) {
      throw const _UnsafeTemplate();
    }
    if (template.id.isEmpty ||
        template.name.isEmpty ||
        template.name.length > PrintTemplateLimits.maxNameLength) {
      throw const FormatException();
    }
    if (_unsafe(template.name) || _unsafe(template.id)) {
      throw const _UnsafeTemplate();
    }

    final dimensions = [
      template.widthMm,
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
    final explicitHeight = template.heightMm;
    if (explicitHeight != null &&
        (!explicitHeight.isFinite ||
            explicitHeight > PrintTemplateLimits.maxPageHeightMm)) {
      throw const FormatException();
    }
    final effectiveHeight = template.resolvedHeightMm;
    if ((template.kind != PrintTemplateKind.sheet &&
            template.heightMm == null) ||
        (effectiveHeight != null &&
            (effectiveHeight < PrintTemplateLimits.minDimensionMm ||
                effectiveHeight > PrintTemplateLimits.maxPageHeightMm)) ||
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

    final nodeCount = template.elements
        .expand((root) => root.descendants)
        .take(PrintTemplateLimits.maxElements + 1)
        .length;
    if (nodeCount > PrintTemplateLimits.maxElements) {
      throw const FormatException();
    }
    for (final root in template.elements) {
      _validateElement(root);
    }
  }

  static void _validateElement(PrintTemplateElement element, {int depth = 0}) {
    if (depth > PrintTemplateLimits.maxElements) {
      throw const FormatException();
    }
    if (element is PrintTextFieldElement) {
      if (_unsafe(element.fieldId)) throw const _UnsafeTemplate();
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
      if (_unsafe(element.fieldId)) throw const _UnsafeTemplate();
      if (element.fieldId.isEmpty ||
          !element.heightMm.isFinite ||
          element.heightMm <= 0 ||
          element.heightMm > PrintTemplateLimits.maxDimensionMm) {
        throw const FormatException();
      }
    } else if (element is PrintImageElement) {
      if ((element.source == PrintImageSource.asset &&
              !PrintImageAssetLoader.isSafeAssetPath(element.assetPath)) ||
          !element.heightMm.isFinite ||
          element.heightMm <= 0 ||
          element.heightMm > PrintTemplateLimits.maxDimensionMm ||
          (element.widthMm != null &&
              (!element.widthMm!.isFinite ||
                  element.widthMm! <= 0 ||
                  element.widthMm! > PrintTemplateLimits.maxDimensionMm))) {
        throw const _UnsafeTemplate();
      }
    } else if (element is PrintDividerElement) {
      if (!element.thicknessMm.isFinite ||
          element.thicknessMm <= 0 ||
          element.thicknessMm > PrintTemplateLimits.maxDimensionMm) {
        throw const FormatException();
      }
    } else if (element is PrintSectionElement) {
      if (element.title.length > PrintTemplateLimits.maxTextLength) {
        throw const FormatException();
      }
      if (_unsafe(element.title)) throw const _UnsafeTemplate();
      for (final child in element.children) {
        _validateElement(child, depth: depth + 1);
      }
    } else if (element is PrintTwoColumnRowElement) {
      if (element.leftRatio < 1 || element.rightRatio < 1) {
        throw const FormatException();
      }
      _validateElement(element.left, depth: depth + 1);
      _validateElement(element.right, depth: depth + 1);
    }
  }

  static bool _unsafe(String text) => RegExp(
    r'<\s*/?\s*(?:[A-Za-z][^>]*>|(?:svg|img|style|script)\b)',
    caseSensitive: false,
  ).hasMatch(text);

  static Map<String, Object?> _map(Object? value) {
    if (value is! Map) throw const FormatException();
    return Map<String, Object?>.from(value);
  }

  static void _keys(
    Map<String, Object?> map,
    Set<String> allowed, {
    Set<String>? required,
  }) {
    final unknown = map.keys.where((key) => !allowed.contains(key)).firstOrNull;
    if (unknown != null) {
      throw _TemplateFieldError(PrintTemplateDecodeError.unknownField, unknown);
    }
    final missing = (required ?? allowed)
        .where((key) => !map.containsKey(key))
        .firstOrNull;
    if (missing != null) {
      throw _TemplateFieldError(
        PrintTemplateDecodeError.invalidValue,
        missing,
        requiredField: true,
      );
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

final class _TemplateFieldError implements Exception {
  const _TemplateFieldError(this.kind, this.path, {this.requiredField = false});

  final PrintTemplateDecodeError kind;
  final String path;
  final bool requiredField;
}

final class _UnsafeTemplate implements Exception {
  const _UnsafeTemplate();
}
