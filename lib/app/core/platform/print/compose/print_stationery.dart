import 'dart:convert';

import '../device/printer_role.dart';
import '../fields/print_field.dart';
import '../template/print_image_asset_loader.dart';
import '../template/print_template.dart';
import 'print_composer.dart';

/// Device-local stationery. Only presentation tokens are configurable.
/// The originating feature retains the order and values of transactions.
final class PrintStationery {
  const PrintStationery({
    this.layout = '',
    this.phone = '',
    this.logo = '',
    this.showPhone = true,
    this.showLogo = true,
    this.showCustomer = true,
    this.showOperator = true,
    this.showBarcode = true,
  });

  final String layout, phone, logo;
  final bool showCustomer, showPhone, showLogo, showOperator, showBarcode;

  Map<String, Object> toJson() => {
    'layout': layout, 'phone': phone, 'logo': logo,
    'showPhone': showPhone, 'showLogo': showLogo,
    'showCustomer': showCustomer,
    'showOperator': showOperator, 'showBarcode': showBarcode,
  };

  static PrintStationery read(Object? raw) {
    if (raw == null) return const PrintStationery();
    final map = raw as Map;
    final result = PrintStationery(
      layout: (map['layout'] as String? ?? '').trim(),
      phone: (map['phone'] as String? ?? '').trim(),
      logo: (map['logo'] as String? ?? '').trim(),
      showPhone: map['showPhone'] as bool? ?? true,
      showLogo: map['showLogo'] as bool? ?? true,
      showCustomer: map['showCustomer'] as bool? ?? true,
      showOperator: map['showOperator'] as bool? ?? true,
      showBarcode: map['showBarcode'] as bool? ?? true,
    );
    if (result.phone.isNotEmpty &&
        !RegExp(r'^[+0-9٠-٩۰-۹ ()./-]{1,36}$').hasMatch(result.phone)) {
      throw const FormatException('Invalid phone');
    }
    if (result.logo.isNotEmpty && !PrintImageAssetLoader.isSafeAssetPath(result.logo)) {
      throw const FormatException('Invalid logo');
    }
    result._tokens();
    return result;
  }

  Map<String, dynamic> _tokens() {
    if (layout.isEmpty) return const {};
    if (layout.length > 2048) throw const FormatException('Layout too large');
    final map = jsonDecode(layout) as Map<String, dynamic>;
    const keys = {'version', 'masthead', 'header', 'footer', 'titlePt', 'totalPt', 'ruleMm', 'logoMm', 'align'};
    if (map['version'] != 1 || !keys.containsAll(map.keys)) {
      throw const FormatException('Unsupported stationery');
    }
    if (map.containsKey('masthead')) {
      final order = map['masthead'];
      if (order is! List || order.length != 3 ||
          !order.toSet().containsAll(['logo', 'header', 'phone'])) {
        throw const FormatException('Invalid header order');
      }
    }
    for (final key in ['header', 'footer']) {
      final value = map[key] ?? '';
      if (value is! String || value.length > 60 ||
          RegExp(r'[<>\x00-\x1f\u202a-\u202e]').hasMatch(value)) {
        throw const FormatException('Invalid text');
      }
    }
    for (final key in ['titlePt', 'totalPt', 'logoMm']) {
      final n = map[key] ?? 12;
      if (n is! int || n < 8 || n > 18) throw const FormatException('Size');
    }
    final rule = map['ruleMm'] ?? 0.3;
    if (rule is! num || !rule.isFinite || rule < 0.15 || rule > 1 ||
        !PrintTextAlignment.values.any((v) => v.name == (map['align'] ?? 'center'))) {
      throw const FormatException('Invalid style');
    }
    return map;
  }

  ComposedDocument apply(ComposedDocument source) {
    if (!source.useStationery) return source;
    final style = _tokens();
    final align = PrintTextAlignment.values.byName(style['align'] as String? ?? 'center');
    final image = showLogo && logo.isNotEmpty
        ? PrintImageElement(assetPath: logo, heightMm: (style['logoMm'] as int? ?? 11).toDouble())
        : null;
    final header = style['header'] as String? ?? '';
    final footer = style['footer'] as String? ?? '';
    Iterable<ComposedElement> decorate(ComposedRecord record) sync* {
      final order = style['masthead'] as List<dynamic>? ?? const ['logo', 'header', 'phone'];
      for (final slot in order) {
        if (slot == 'logo' && image != null) yield ComposedElement(templateElement: image);
        if (slot == 'header' && header.isNotEmpty) {
          yield printLine(header, size: PrintTypeScale.title, bold: true, align: align);
        }
        if (slot == 'phone' && showPhone && phone.isNotEmpty) yield printLine(phone, align: align);
      }
      for (final element in record.elements.expand((row) =>
          row.templateElement is PrintSectionElement && row.value is PrintTextValue
              ? row.children : [row])) {
        final t = element.templateElement;
        if (!showBarcode && t is PrintBarcodeElement) continue;
        if (t is PrintTextFieldElement) {
          if (!showCustomer && t.fieldId == 'customer') continue;
          if (!showOperator && t.fieldId == 'operator') continue;
          if (t.fieldId == 'title' || t.fieldId == 'total') {
            yield printLine((element.value as PrintTextValue).value,
              id: t.fieldId, bold: true, align: align,
              size: style['${t.fieldId}Pt'] as int? ?? t.fontSizePt);
            continue;
          }
        }
        if (t is PrintDividerElement && style['ruleMm'] != null) {
          yield printRule((style['ruleMm'] as num).toDouble());
          continue;
        }
        yield element;
      }
      if (footer.isNotEmpty) yield printLine(footer, size: PrintTypeScale.table, align: align);
    }
    return ComposedDocument(
      template: image == null ? source.template : source.template.copyWith(
        elements: [image, ...source.template.elements],
      ),
      records: [
        for (final record in source.records)
          ComposedRecord(decorate(record), sourceIndex: record.sourceIndex),
      ],
      issues: source.issues,
    );
  }
}

/// Physical typography in points, independent of screen scaling.
abstract final class PrintTypeScale {
  static const table = 8;
  static const report = 10;
  static const heading = 11;
  static const title = 12;
  static const emphasis = 13;
  static const merchant = 14;
  static const pageTitle = 16;
}

ComposedElement printLine(String text, {
  String id = 'body',
  int size = 9,
  bool bold = false,
  PrintTextAlignment align = PrintTextAlignment.start,
}) => ComposedElement(
  templateElement: PrintTextFieldElement(
    fieldId: id, fontSizePt: size, bold: bold, alignment: align,
  ),
  value: PrintTextValue(text),
);

ComposedElement printRule([double thickness = 0.3]) => ComposedElement(
  templateElement: PrintDividerElement(thicknessMm: thickness),
);

/// Equal-width cells using the same nested row primitive as the editor.
ComposedElement printColumns(List<ComposedElement> cells) {
  if (cells.length == 1) return cells.single;
  final left = cells.first;
  final right = printColumns(cells.sublist(1));
  return ComposedElement(
    templateElement: PrintTwoColumnRowElement(
      left: left.templateElement, right: right.templateElement,
      rightRatio: cells.length - 1,
    ),
    children: [left, right],
  );
}

ComposedDocument printA4({
  required String id, required String title,
  required List<List<ComposedElement>> pages,
}) => ComposedDocument(
  useStationery: true,
  template: PrintTemplate(
    id: id, name: title, kind: PrintTemplateKind.sheet,
    printerRole: PrinterRole.document, widthMm: 210, heightMm: 297,
    schemaVersion: 1, elements: const [],
    margins: const PrintMargins(topMm: 10, bottomMm: 10, leftMm: 10, rightMm: 10),
    sheet: const PrintSheetLayout(columns: 1, rows: 1, cellWidthMm: 190, cellHeightMm: 277),
  ),
  records: [
    for (final (index, page) in pages.indexed)
      ComposedRecord([
        printLine(title, id: 'title', size: PrintTypeScale.pageTitle, bold: true, align: PrintTextAlignment.center),
        printRule(0.55),
        ...page,
        printRule(),
        printLine('${index + 1} / ${pages.length}', size: PrintTypeScale.table, align: PrintTextAlignment.center),
      ], sourceIndex: index),
  ],
  issues: const [],
);

/// Keep a plain-text transcript for copy/accessibility alongside the visual rows.
ComposedElement receiptBody(List<ComposedElement> rows) => ComposedElement(
  templateElement: PrintSectionElement(
    title: '', children: rows.map((row) => row.templateElement),
  ),
  value: PrintTextValue(receiptTranscript(rows)),
  children: rows,
);

String receiptTranscript(List<ComposedElement> rows) => rows
    .map((row) => row.value).whereType<PrintTextValue>()
    .map((text) => text.value).join('\n');
