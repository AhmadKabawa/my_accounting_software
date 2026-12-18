import 'dart:convert';

import '../device/printer_role.dart';
import '../label/barcode_symbology.dart';
import 'print_template.dart';
import 'print_template_limits.dart';

enum PrintTemplateDecodeError { malformedJson, invalidShape, unknownSchemaVersion, unknownField, unsafeContent, outOfBounds, invalidValue }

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
  static String encode(PrintTemplate template) => jsonEncode(_templateToJson(template));

  static PrintTemplateDecodeResult decode(String source) {
    if (source.length > PrintTemplateLimits.maxDecodeLength) {
      return const PrintTemplateDecodeFailure(PrintTemplateDecodeError.outOfBounds);
    }
    Object? value;
    try {
      value = jsonDecode(source);
    } on FormatException {
      return const PrintTemplateDecodeFailure(PrintTemplateDecodeError.malformedJson);
    }
    try {
      if (value is! Map) throw const FormatException();
      final root = _map(value);
      _keys(root, {'schemaVersion','id','name','kind','printerRole','widthMm','heightMm','margins','elements','sheet'}, required: {'schemaVersion','id','name','kind','printerRole','widthMm','heightMm','margins','elements'});
      final version = _int(root['schemaVersion']);
      if (version != PrintTemplateLimits.currentSchemaVersion) {
        return const PrintTemplateDecodeFailure(PrintTemplateDecodeError.unknownSchemaVersion);
      }
      final elementsRaw = root['elements'];
      if (elementsRaw is! List || elementsRaw.length > PrintTemplateLimits.maxElements) {
        return const PrintTemplateDecodeFailure(PrintTemplateDecodeError.outOfBounds);
      }
      final margins = _map(root['margins']);
      _keys(margins, {'topMm','rightMm','bottomMm','leftMm'});
      final template = PrintTemplate(
        id: _string(root['id'], PrintTemplateLimits.maxIdLength),
        name: _string(root['name'], PrintTemplateLimits.maxNameLength),
        kind: PrintTemplateKind.values.byName(_string(root['kind'], PrintTemplateLimits.maxEnumNameLength)),
        printerRole: PrinterRole.values.byName(_string(root['printerRole'], PrintTemplateLimits.maxEnumNameLength)),
        widthMm: _number(root['widthMm']),
        heightMm: _number(root['heightMm']),
        schemaVersion: version,
        margins: PrintMargins(
          topMm: _number(margins['topMm']),
          rightMm: _number(margins['rightMm']),
          bottomMm: _number(margins['bottomMm']),
          leftMm: _number(margins['leftMm']),
        ),
        elements: elementsRaw.map((e) => _element(_map(e))).toList(growable: false),
        sheet: root['sheet'] == null ? null : _sheet(_map(root['sheet'])),
      );
      _validate(template);
      return PrintTemplateDecoded(template);
    } on _UnknownField {
      return const PrintTemplateDecodeFailure(PrintTemplateDecodeError.unknownField);
    } on _UnsafeTemplate {
      return const PrintTemplateDecodeFailure(PrintTemplateDecodeError.unsafeContent);
    } on FormatException {
      return const PrintTemplateDecodeFailure(PrintTemplateDecodeError.invalidValue);
    } on Object {
      return const PrintTemplateDecodeFailure(PrintTemplateDecodeError.invalidShape);
    }
  }

  static Map<String, Object?> _templateToJson(PrintTemplate t) => {
    'schemaVersion': t.schemaVersion, 'id': t.id, 'name': t.name,
    'kind': t.kind.name, 'printerRole': t.printerRole.name,
    'widthMm': t.widthMm, 'heightMm': t.heightMm,
    'margins': {'topMm': t.margins.topMm, 'rightMm': t.margins.rightMm, 'bottomMm': t.margins.bottomMm, 'leftMm': t.margins.leftMm},
    'elements': t.elements.map(_elementToJson).toList(growable: false),
    if (t.sheet != null) 'sheet': _sheetToJson(t.sheet!),
  };

  static Map<String, Object?> _sheetToJson(PrintSheetLayout sheet) => {
    'columns': sheet.columns,
    'rows': sheet.rows,
    'cellWidthMm': sheet.cellWidthMm,
    'cellHeightMm': sheet.cellHeightMm,
    'gapXMm': sheet.gapXMm,
    'gapYMm': sheet.gapYMm,
  };

  static PrintSheetLayout _sheet(Map<String, Object?> map) {
    _keys(map, {'columns','rows','cellWidthMm','cellHeightMm','gapXMm','gapYMm'}, required: {'columns','rows','cellWidthMm','cellHeightMm'});
    return PrintSheetLayout(
      columns: _int(map['columns']),
      rows: _int(map['rows']),
      cellWidthMm: _number(map['cellWidthMm']),
      cellHeightMm: _number(map['cellHeightMm']),
      gapXMm: map.containsKey('gapXMm') ? _number(map['gapXMm']) : 0,
      gapYMm: map.containsKey('gapYMm') ? _number(map['gapYMm']) : 0,
    );
  }

  static Map<String, Object?> _elementToJson(PrintTemplateElement e) {
    if (e is PrintTextFieldElement) return {'type':'field','fieldId':e.fieldId,'caption':e.caption,'fontSizePt':e.fontSizePt,'bold':e.bold,'alignment':e.alignment.name,'priority':e.priority,'visible':e.visible};
    if (e is PrintStaticTextElement) return {'type':'static','text':e.text,'fontSizePt':e.fontSizePt,'bold':e.bold,'alignment':e.alignment.name};
    if (e is PrintBarcodeElement) return {'type':'barcode','fieldId':e.fieldId,'symbology':e.symbology.name,'showValue':e.showValue,'heightMm':e.heightMm};
    if (e is PrintTwoColumnRowElement) return {'type':'row','left':_elementToJson(e.left),'right':_elementToJson(e.right),'leftRatio':e.leftRatio,'rightRatio':e.rightRatio};
    throw const FormatException('Unknown template element');
  }

  static PrintTemplateElement _element(Map<String, Object?> m, {int depth = 0}) {
    if (depth > PrintTemplateLimits.maxElements) throw const FormatException();
    final type = _string(m['type'], PrintTemplateLimits.maxElementTypeLength);
    switch (type) {
      case 'field':
        _keys(m, {'type','fieldId','caption','fontSizePt','bold','alignment','priority','visible'}, required: {'type','fieldId','fontSizePt','bold','alignment','priority','visible'});
        final caption = m['caption'];
        if (caption != null && caption is! String) throw const FormatException();
        return PrintTextFieldElement(fieldId:_string(m['fieldId'],PrintTemplateLimits.maxFieldIdLength), caption:caption as String?, fontSizePt:_int(m['fontSizePt']), bold:_bool(m['bold']), alignment:PrintTextAlignment.values.byName(_string(m['alignment'],PrintTemplateLimits.maxEnumNameLength)), priority:_int(m['priority']), visible:_bool(m['visible']));
      case 'static':
        _keys(m, {'type','text','fontSizePt','bold','alignment'});
        return PrintStaticTextElement(_string(m['text'],PrintTemplateLimits.maxTextLength),fontSizePt:_int(m['fontSizePt']),bold:_bool(m['bold']),alignment:PrintTextAlignment.values.byName(_string(m['alignment'],PrintTemplateLimits.maxEnumNameLength)));
      case 'barcode':
        _keys(m, {'type','fieldId','symbology','showValue','heightMm'});
        return PrintBarcodeElement(fieldId:_string(m['fieldId'],PrintTemplateLimits.maxFieldIdLength),symbology:BarcodeSymbology.values.byName(_string(m['symbology'],PrintTemplateLimits.maxEnumNameLength)),showValue:_bool(m['showValue']),heightMm:_number(m['heightMm']));
      case 'row':
        _keys(m, {'type','left','right','leftRatio','rightRatio'});
        return PrintTwoColumnRowElement(left:_element(_map(m['left']), depth:depth + 1),right:_element(_map(m['right']), depth:depth + 1),leftRatio:_int(m['leftRatio']),rightRatio:_int(m['rightRatio']));
      default: throw const FormatException('Unknown element type');
    }
  }

  static void _validate(PrintTemplate t) {
    if (t.id.isEmpty || t.name.isEmpty || t.name.length > PrintTemplateLimits.maxNameLength) throw const FormatException();
    if (_unsafe(t.name)) throw const _UnsafeTemplate();
    for (final n in [t.widthMm,t.heightMm,t.margins.topMm,t.margins.rightMm,t.margins.bottomMm,t.margins.leftMm]) {
      if (!n.isFinite || n < 0 || n > PrintTemplateLimits.maxDimensionMm) throw const FormatException();
    }
    if (t.widthMm < PrintTemplateLimits.minDimensionMm || t.heightMm < PrintTemplateLimits.minDimensionMm) throw const FormatException();
    if (t.elements.length > PrintTemplateLimits.maxElements) throw const FormatException();
    final sheet = t.sheet;
    if (t.kind == PrintTemplateKind.sheet) {
      if (sheet == null || sheet.columns < 1 || sheet.rows < 1 ||
          sheet.cellWidthMm <= 0 || sheet.cellHeightMm <= 0 ||
          sheet.gapXMm < 0 || sheet.gapYMm < 0 ||
          !sheet.cellWidthMm.isFinite || !sheet.cellHeightMm.isFinite ||
          !sheet.gapXMm.isFinite || !sheet.gapYMm.isFinite) {
        throw const FormatException();
      }
      final gridWidth = sheet.columns * sheet.cellWidthMm +
          (sheet.columns - 1) * sheet.gapXMm;
      final gridHeight = sheet.rows * sheet.cellHeightMm +
          (sheet.rows - 1) * sheet.gapYMm;
      if (gridWidth > t.widthMm - t.margins.leftMm - t.margins.rightMm ||
          gridHeight > t.heightMm - t.margins.topMm - t.margins.bottomMm) {
        throw const FormatException();
      }
    } else if (sheet != null) {
      throw const FormatException();
    }
    for (final e in t.elements) { _validateElement(e); }
  }
  static void _validateElement(PrintTemplateElement e, {int depth = 0}) {
    if (depth > PrintTemplateLimits.maxElements) throw const FormatException();
    if (e is PrintTextFieldElement) {
      if (e.fieldId.isEmpty || e.fontSizePt < PrintTemplateLimits.minFontSizePt || e.fontSizePt > PrintTemplateLimits.maxFontSizePt || e.priority < 0 || (e.caption?.length ?? 0) > PrintTemplateLimits.maxTextLength) throw const FormatException();
      final caption = e.caption;
      if (caption != null && _unsafe(caption)) throw const _UnsafeTemplate();
    } else if (e is PrintStaticTextElement) {
      if (e.text.length > PrintTemplateLimits.maxTextLength || e.fontSizePt < PrintTemplateLimits.minFontSizePt || e.fontSizePt > PrintTemplateLimits.maxFontSizePt) throw const FormatException();
      if (_unsafe(e.text)) throw const _UnsafeTemplate();
    } else if (e is PrintBarcodeElement) {
      if (e.fieldId.isEmpty || !e.heightMm.isFinite || e.heightMm <= 0 || e.heightMm > PrintTemplateLimits.maxDimensionMm) throw const FormatException();
    } else if (e is PrintTwoColumnRowElement) {
      if (e.leftRatio < 1 || e.rightRatio < 1) throw const FormatException();
      _validateElement(e.left, depth:depth + 1); _validateElement(e.right, depth:depth + 1);
    }
  }
  static bool _unsafe(String text) => RegExp(r'<[A-Za-z][^>]*>').hasMatch(text) || text.contains('</');
  static Map<String,Object?> _map(Object? value) {
    if (value is! Map) throw const FormatException();
    return Map<String,Object?>.from(value);
  }
  static void _keys(Map<String,Object?> m, Set<String> allowed, {Set<String>? required}) {
    if (m.keys.any((key) => !allowed.contains(key))) throw const _UnknownField();
    final requiredKeys = required ?? allowed;
    if (requiredKeys.any((key) => !m.containsKey(key))) throw const FormatException();
  }
  static String _string(Object? v,int max) { if(v is! String || v.length > max) throw const FormatException(); return v; }
  static int _int(Object? v) { if(v is! int) throw const FormatException(); return v; }
  static double _number(Object? v) { if(v is! num || !v.isFinite) throw const FormatException(); return v.toDouble(); }
  static bool _bool(Object? v) { if(v is! bool) throw const FormatException(); return v; }
}
final class _UnknownField implements Exception { const _UnknownField(); }
final class _UnsafeTemplate implements Exception { const _UnsafeTemplate(); }
