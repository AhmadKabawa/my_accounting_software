import 'package:accounting_software/app/core/platform/export/xlsx_report_encoder.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'statement_export_sheet.dart';

ComposedDocument composeStatementPdf(StatementExportSheet sheet) {
  final template = PrintTemplate(
    id: 'builtin.finance.statement.a4',
    name: sheet.title,
    kind: PrintTemplateKind.sheet,
    printerRole: PrinterRole.document,
    widthMm: 210,
    heightMm: 297,
    schemaVersion: 1,
    margins: const PrintMargins(
      topMm: 10,
      bottomMm: 10,
      leftMm: 10,
      rightMm: 10,
    ),
    sheet: const PrintSheetLayout(
      columns: 1,
      rows: 1,
      cellWidthMm: 190,
      cellHeightMm: 277,
    ),
    elements: const [],
  );
  const rowsPerPage = 10;
  final records = <ComposedRecord>[];
  for (
    var offset = 0;
    offset < sheet.rows.length || offset == 0;
    offset += rowsPerPage
  ) {
    final rows = sheet.rows.skip(offset).take(rowsPerPage);
    final heading = sheet.metadata.first;
    records.add(
      ComposedRecord([
        _text('${heading.$1} · ${heading.$2}', emphasis: true),
        _text(
          sheet.metadata
              .skip(1)
              .map((entry) => '${entry.$1}: ${entry.$2}')
              .join('\n'),
        ),
        _divider(),
        if (rows.isEmpty) _text(sheet.empty),
        for (final row in rows) ...[_movement(sheet, row), _divider()],
        if (offset + rowsPerPage >= sheet.rows.length) ...[
          _text(sheet.totalsTitle, emphasis: true),
          for (final (label, cell) in sheet.totals)
            _text('$label: ${cell.display}'),
        ],
      ], sourceIndex: records.length),
    );
  }
  return ComposedDocument(
    template: template,
    records: records,
    issues: const [],
  );
}

ComposedElement _movement(StatementExportSheet sheet, List<ReportCell> row) {
  String lines(int start, int end) => [
    for (var index = start; index < end; index++)
      '${sheet.headers[index]}: ${row[index].display}',
  ].join('\n');
  final ref = _text(lines(0, 3));
  final money = _text(lines(3, row.length));
  final left = sheet.rtl ? money : ref;
  final right = sheet.rtl ? ref : money;
  return ComposedElement(
    templateElement: PrintTwoColumnRowElement(
      left: left.templateElement,
      right: right.templateElement,
    ),
    children: [left, right],
  );
}

ComposedElement _text(String value, {bool emphasis = false}) => ComposedElement(
  templateElement: PrintStaticTextElement(
    value,
    fontSizePt: emphasis ? 12 : 9,
    bold: emphasis,
  ),
);
ComposedElement _divider() => ComposedElement(
  templateElement: const PrintDividerElement(thicknessMm: 0.15),
);
