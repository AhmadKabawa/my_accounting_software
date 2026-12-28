import 'package:accounting_software/app/core/platform/export/xlsx_report_encoder.dart';
import 'package:decimal/decimal.dart';
import 'package:excel_community/excel_community.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Arabic XLSX preserves identifiers, decimals and exact long amounts',
    () {
      final file = encodeXlsxReport(
        rightToLeft: true,
        rows: [
          [
            const ReportCell.text('كشف حساب الطرف'),
            const ReportCell.text('0001234'),
            const ReportCell.text('=SUM(1,2)'),
            ReportCell.number('formatted', Decimal.parse('123.456')),
            ReportCell.number('formatted', Decimal.parse('123456789012345.67')),
          ],
        ],
      );
      final sheet = Excel.decodeBytes(file).tables.values.single;
      expect(sheet.isRTL, isTrue);
      final values = sheet.rows.single.map((cell) => cell?.value).toList();
      expect(values[0].toString(), 'كشف حساب الطرف');
      expect(values[1], isA<TextCellValue>());
      expect(values[1].toString(), '0001234');
      expect(values[2], isA<TextCellValue>());
      expect(values[3], isA<DoubleCellValue>());
      expect(values[3].toString(), '123.456');
      expect(values[4], isA<TextCellValue>());
      expect(values[4].toString(), '123456789012345.67');
    },
  );
}
