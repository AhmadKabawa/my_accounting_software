import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/pos/domain/pos_shift_read_repository.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/domain/pos_shift_history.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_report_document.dart';
import 'package:flutter_test/flutter_test.dart';

PosJson session({required bool open, bool privileged = false}) => {
  'pos_session_id': 7,
  'branch_id': 2,
  'cashier_username': 'Cashier',
  'terminal_name': 'Till 2',
  'status': open ? 'OPEN' : 'CLOSED',
  'opened_at': '2026-12-28T08:00:00Z',
  'closed_at': open ? null : '2026-12-28T10:00:00Z',
  'invoices_count': 3,
  'can_view_balances': privileged,
};

PosJson amount(int id, String code, int decimals, String value) => {
  'currency_id': id,
  'currency_code': code,
  'decimal_places': decimals,
  'amount': value,
  'method': 'CASH',
};

PosHistoryBalanceLine liveLine(int id, String code, String expected) =>
    PosHistoryBalanceLine(
      accountId: id + 10,
      currencyCode: code,
      paymentMethod: 'CASH',
      opening: Money.parse('10', id),
      receipts: Money.parse('2.30', id),
      payouts: Money.parse('1', id),
      changeGiven: Money.parse('0', id),
      expected: Money.parse(expected, id),
    );

PosHistoryBalances balances({int sessionId = 7}) => PosHistoryBalances(
  sessionId: sessionId,
  asOf: DateTime.utc(2026, 12, 28, 9),
  lines: [liveLine(1, 'USD', '987.65'), liveLine(2, 'SYP', '5000')],
);

PosClosedShiftDetail closed({bool open = false}) =>
    PosClosedShiftDetail.fromJson({
      'session': session(open: open),
      'opening': [
        amount(1, 'USD', 2, '10.00'),
        amount(2, 'SYP', 0, '5000'),
      ],
      'receipts': [amount(1, 'USD', 2, '7.25')],
      'returns': [amount(1, 'USD', 2, '1.50')],
      'expenses': [amount(2, 'SYP', 0, '100')],
      'reconciliations': [
        {
          ...amount(1, 'USD', 2, '0'),
          'counted': '15.00',
          'expected': '15.75',
          'difference': '-0.75',
          'count_date': '2026-12-28T10:00:00Z',
          'status': 'POSTED',
          'reason': 'Count difference',
          'reversal_of_id': null,
        },
      ],
      'documents': [],
    });

String printText(ComposedDocument doc) {
  expect(doc.issues, isEmpty);
  expect(doc.template.isContinuousReceiptRoll, isTrue);
  expect(doc.template.printerRole, PrinterRole.receipt);
  return (doc.records.single.elements.single.value as PrintTextValue).value;
}

void main() {
  test('A4 report uses document role with the authorized X amounts', () {
    final doc = composePosXReport(
      widthMm: 210,
      session: PosShiftHistoryRecord.fromJson(session(open: true, privileged: true)),
      balances: balances(), label: (key) => key.en, date: (value) => value.toIso8601String(),
    );
    expect(doc.template.printerRole, PrinterRole.document);
    expect(doc.template.resolvedHeightMm, 297);
    expect(receiptTranscript(doc.records.expand((r) => r.elements).toList()), contains('987.65'));
  });
  for (final (width, ar) in [(58.0, true), (80.0, false)]) {
    test('X uses server amounts and native currencies, $width RTL $ar', () {
      final doc = composePosXReport(
        widthMm: width,
        session: PosShiftHistoryRecord.fromJson(
          session(open: true, privileged: true),
        ),
        balances: balances(),
        label: (key) => ar ? key.ar : key.en,
        date: (value) => value.toIso8601String(),
      );
      expect(doc.template.widthMm, width);
      final value = printText(doc);
      expect(value, startsWith('X'));
      expect(value, contains('987.65')); // deliberately not computed locally
      expect(value, contains('5,000'));
      expect(value, contains('USD'));
      expect(value, contains('SYP'));
      expect(value, contains('2026-12-28T09:00:00'));
      expect(value, isNot(contains('Count difference')));
    });

    test('Z includes each closed projection section, $width RTL $ar', () {
      final doc = composePosZReport(
        widthMm: width,
        sessionId: 7,
        detail: closed(),
        label: (key) => ar ? key.ar : key.en,
        date: (value) => value.toIso8601String(),
      );
      expect(doc.template.widthMm, width);
      final value = printText(doc);
      expect(value, startsWith('Z'));
      expect(value, contains('USD'));
      expect(value, contains('SYP'));
      for (final amount in ['10.00', '5,000', '7.25', '1.50', '100', '15.75', '−0.75']) {
        expect(value, contains(amount));
      }
      expect(value, contains('Count difference'));
      expect(value, contains('2026-12-28T10:00:00'));
    });
  }

  test('X rejects blind cashier, closed shift and mismatched payload', () {
    for (final (metadata, payload) in [
      (session(open: true), balances()),
      (session(open: false, privileged: true), balances()),
      (session(open: true, privileged: true), balances(sessionId: 9)),
    ]) {
      expect(
        () => composePosXReport(
          widthMm: 80,
          session: PosShiftHistoryRecord.fromJson(metadata),
          balances: payload,
          label: (key) => key.en,
          date: (value) => value.toIso8601String(),
        ),
        throwsStateError,
      );
    }
  });

  test('Z rejects open shifts and wrong session IDs', () {
    for (final (id, detail) in [(7, closed(open: true)), (9, closed())]) {
      expect(
        () => composePosZReport(
          widthMm: 80,
          sessionId: id,
          detail: detail,
          label: (key) => key.en,
          date: (value) => value.toIso8601String(),
        ),
        throwsStateError,
      );
    }
  });
}
