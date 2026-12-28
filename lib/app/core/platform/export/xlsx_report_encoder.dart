import 'dart:typed_data';

import 'package:decimal/decimal.dart';
import 'package:excel_community/excel_community.dart';

/// A label or a Decimal whose displayed form is also available to print.
final class ReportCell {
  const ReportCell.text(this.display) : number = null;
  const ReportCell.number(this.display, Decimal value) : number = value;

  final String display;
  final Decimal? number;
}

Uint8List encodeXlsxReport({
  required bool rightToLeft,
  required Iterable<Iterable<ReportCell>> rows,
}) {
  final workbook = Excel.createExcel();
  final sheet = workbook[workbook.getDefaultSheet()!];
  sheet.isRTL = rightToLeft;
  for (final row in rows) {
    sheet.appendRow(row.map(_encode).toList(growable: false));
  }
  final bytes = workbook.encode();
  if (bytes == null) throw StateError('Could not encode workbook.');
  return Uint8List.fromList(bytes);
}

CellValue _encode(ReportCell cell) {
  final amount = cell.number;
  if (amount == null) return TextCellValue(cell.display);
  final exact = amount.toString();
  final significant = exact
      .replaceAll(RegExp(r'[^0-9]'), '')
      .replaceFirst(RegExp(r'^0+'), '')
      .replaceFirst(RegExp(r'0+$'), '');
  // Excel stores at most 15 significant decimal digits. Keep larger exact
  // amounts as text to prevent silent changes when a workbook is opened.
  final serialized = amount.toDouble();
  if (significant.length > 15 ||
      !serialized.isFinite ||
      (serialized == 0 && amount != Decimal.zero)) {
    return TextCellValue(exact);
  }
  final integer = int.tryParse(exact);
  return integer == null ? DoubleCellValue(serialized) : IntCellValue(integer);
}
