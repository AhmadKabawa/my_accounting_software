import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('stationery rejects unknown instructions, unsafe logos and invalid sizes', () {
    for (final value in [
      {'layout': '{"version":1,"script":"x"}'},
      {'layout': '{"version":1,"totalPt":500}'},
      {'logo': '../x.png'},
      {'phone': '123\n456'},
    ]) {
      expect(PrinterRoleSettings.fromJson({'stationery': value}), isNull);
    }
    expect(PrinterRoleSettings.fromJson({})!.stationery.layout, isEmpty);
  });

  test('role settings round trip and apply only to the printed copy', () {
    final settings = PrinterRoleSettings.fromJson({
      'stationery': {
        'phone': '+12345', 'showOperator': false,
        'layout': '{"version":1,"totalPt":16,"footer":"Thanks"}',
      },
    })!;
    final profile = PrinterRoleSettings.fromJson(settings.toJson())!.stationery;
    final body = receiptBody([
      printLine('Cashier', id: 'operator'), printLine('123', id: 'total'),
    ]);
    final source = printA4(id: 'test', title: 'Title', pages: [[body]]);
    final result = profile.apply(source);
    final rows = result.records.single.elements;
    expect(receiptTranscript(rows), contains('+12345'));
    expect(receiptTranscript(rows), isNot(contains('Cashier')));
    expect(receiptTranscript(rows), endsWith('Thanks'));
    expect((body.value as PrintTextValue).value, 'Cashier\n123');
    expect(rows.map((e) => e.templateElement).whereType<PrintTextFieldElement>()
        .singleWhere((e) => e.fieldId == 'total').fontSizePt, 16);
  });
}
