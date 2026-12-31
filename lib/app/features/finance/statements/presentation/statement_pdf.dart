import 'package:accounting_software/app/core/platform/print/print.dart';
import 'statement_export_sheet.dart';

ComposedDocument composeStatementPdf(StatementExportSheet sheet) {
  ComposedElement row(List<String> cells, {bool bold = false}) => printColumns([
    for (final value in sheet.rtl ? cells.reversed : cells)
      printLine(value, size: PrintTypeScale.table, bold: bold, align: PrintTextAlignment.center),
  ]);
  const count = 10;
  final pages = <List<ComposedElement>>[];
  for (var offset = 0; offset < sheet.rows.length || offset == 0; offset += count) {
    pages.add([
      printLine(sheet.metadata.first.$2, bold: true, size: PrintTypeScale.emphasis),
      for (final (key, value) in sheet.metadata.skip(1))
        printLine('$key: $value'),
      printRule(),
      row(sheet.headers, bold: true),
      printRule(),
      if (sheet.rows.isEmpty) printLine(sheet.empty),
      for (final entry in sheet.rows.skip(offset).take(count)) ...[
        row([for (final cell in entry) cell.display]),
        printRule(0.15),
      ],
      if (offset + count >= sheet.rows.length) ...[
        printLine(sheet.totalsTitle, size: PrintTypeScale.heading, bold: true),
        row([for (final item in sheet.totals) item.$1], bold: true),
        row([for (final item in sheet.totals) item.$2.display], bold: true),
      ],
    ]);
  }
  return printA4(id: 'builtin.finance.statement.a4', title: sheet.title, pages: pages);
}
