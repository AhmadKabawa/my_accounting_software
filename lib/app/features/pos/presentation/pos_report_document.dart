import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

import '../domain/pos_keys.dart';
import '../domain/pos_shift_read_repository.dart';
import '../domain/pos_shift_history.dart';

typedef PosReportLabel = String Function(PosKeys);
typedef PosReportDate = String Function(DateTime);

/// X is a non-closing snapshot. Call only with fresh server-authorized metadata
/// and the matching pos_shift_balances response; never fetch live balances from
/// the print surface. Missing authorization is a hard failure, not a redacted X.
ComposedDocument composePosXReport({
  required double widthMm,
  required PosShiftHistoryRecord session,
  required PosHistoryBalances balances,
  required PosReportLabel label,
  required PosReportDate date,
}) {
  if (!session.isOpen ||
      session.closed != null ||
      !session.canViewBalances ||
      balances.sessionId != session.id) {
    throw StateError('X report requires an authorized open shift');
  }
  final lines = balances.lines;
  final title = 'X · ${label(PosKeys.shiftBalances)}';
  return _compose(
    widthMm: widthMm,
    kind: 'x',
    title: title,
    lines: [
      title,
      ..._identity(session, label, date),
      '${label(PosKeys.shiftDate)}: ${date(balances.asOf)}',
      if (lines.isEmpty) label(PosKeys.noResults),
      for (final row in lines) ...[
        '',
        '${row.currencyCode} · ${_method(row.paymentMethod, label)}',
        '${label(PosKeys.account)}: ${row.accountId}',
        for (final (key, amount) in [
          (PosKeys.opening, row.opening),
          (PosKeys.receipts, row.receipts),
          (PosKeys.payouts, row.payouts),
          (PosKeys.change, row.changeGiven),
          (PosKeys.expected, row.expected),
        ])
          '${label(key)}: ${_liveAmount(row, amount)}',
      ],
    ],
  );
}

/// Z is read-only and uses only the closed-shift projection from migration 75.
/// It cannot be composed from a live X payload or a locally calculated drawer.
ComposedDocument composePosZReport({
  required double widthMm,
  required int sessionId,
  required PosClosedShiftDetail detail,
  required PosReportLabel label,
  required PosReportDate date,
}) {
  final session = detail.session;
  if (session.id != sessionId ||
      session.status != 'CLOSED' ||
      session.closed == null) {
    throw StateError('Z report requires the requested closed shift');
  }
  final title = 'Z · ${label(PosKeys.shiftHistoryDetail)}';
  return _compose(
    widthMm: widthMm,
    kind: 'z',
    title: title,
    lines: [
      title,
      ..._identity(session, label, date),
      '${label(PosKeys.shiftClosedAt)}: ${date(session.closed!)}',
      ..._amounts(PosKeys.openingBalances, detail.opening, label),
      ..._amounts(PosKeys.receipts, detail.receipts, label),
      ..._amounts(PosKeys.shiftRefunds, detail.refunds, label),
      label(PosKeys.shiftRefundScope),
      ..._amounts(PosKeys.shiftExpenses, detail.expenses, label),
      '',
      label(PosKeys.reconcileHistory),
      if (detail.reconciliations.isEmpty) label(PosKeys.noResults),
      for (final row in detail.reconciliations) ...[
        '',
        '${label(PosKeys.shiftDate)}: ${date(row.date)}',
        '${label(PosKeys.shiftStatus)}: ${label(row.reversal ? PosKeys.reverse : row.status == 'REVERSED' ? PosKeys.reversedStatus : PosKeys.reconcileHistory)}',
        '${label(PosKeys.shiftCounted)}: ${_format(row.counted, row.currency)}',
        '${label(PosKeys.expected)}: ${_format(row.expected, row.currency)}',
        '${label(PosKeys.difference)}: ${_format(row.difference, row.currency)}',
        if (row.reason case final reason?)
          '${label(PosKeys.reason)}: $reason',
      ],
    ],
  );
}

List<String> _identity(
  PosShiftHistoryRecord session,
  PosReportLabel label,
  PosReportDate date,
) => [
  '${label(PosKeys.shiftHistoryDetail)} #${session.id}',
  '${label(PosKeys.branch)}: #${session.branch}',
  '${label(PosKeys.terminal)}: ${session.terminal}',
  if (session.cashier case final cashier?)
    '${label(PosKeys.shiftCashier)}: $cashier',
  '${label(PosKeys.shiftOpened)}: ${date(session.opened)}',
  '${label(PosKeys.shiftInvoiceCount)}: ${session.invoices}',
];

String _format(Money value, CurrencyDisplay currency) =>
    AmountFormatter.format(value, currency: currency);

String _method(Object? method, PosReportLabel label) => label(switch (method) {
  'CASH' => PosKeys.cash,
  'CARD' => PosKeys.card,
  'BANK_TRANSFER' => PosKeys.transfer,
  'E_WALLET' => PosKeys.wallet,
  _ => PosKeys.unknownMethod,
});

String _liveAmount(PosHistoryBalanceLine row, Money money) {
  // The live RPC returns exact decimal text, not decimal_places. Retain the
  // amount's scale and native currency rather than exchange/aggregate it.
  return _format(
    money,
    CurrencyDisplay(
      currencyId: money.currencyId,
      decimalPlaces: money.amount.scale,
      label: row.currencyCode,
    ),
  );
}

List<String> _amounts(
  PosKeys title,
  List<PosShiftAmount> rows,
  PosReportLabel label,
) => [
  '',
  label(title),
  if (rows.isEmpty) label(PosKeys.noResults),
  for (final row in rows)
    '${row.method == null ? '' : '${_method(row.method, label)}: '}${_format(row.money, row.currency)}',
];

ComposedDocument _compose({
  required double widthMm,
  required String kind,
  required String title,
  required List<String> lines,
}) {
  if (widthMm == 210) {
    const count = 19;
    final body = lines.skip(1).toList();
    return printA4(
      id: 'builtin.pos.report.$kind.a4',
      title: title,
      pages: [
        for (var i = 0; i < body.length || i == 0; i += count)
          [
            for (var j = i; j < body.length && j < i + count; j++)
              if (body[j].isEmpty)
                printRule()
              else
                printLine(body[j], bold: j == 0 || body[j - 1].isEmpty, size: PrintTypeScale.report),
          ],
      ],
    );
  }
  if (widthMm != 58 && widthMm != 80) {
    throw ArgumentError.value(widthMm, 'widthMm');
  }
  return PrintComposer.compose(
    template: PrintTemplate(
      id: 'builtin.pos.report.$kind.${widthMm.toInt()}',
      name: title,
      kind: PrintTemplateKind.label,
      printerRole: PrinterRole.receipt,
      widthMm: widthMm,
      heightMm: null,
      schemaVersion: 1,
      margins: const PrintMargins(
        topMm: 3,
        bottomMm: 3,
        leftMm: 3,
        rightMm: 3,
      ),
      elements: const [
        PrintTextFieldElement(fieldId: 'report', fontSizePt: 9),
      ],
    ),
    records: [PrintRecord({'report': PrintTextValue(lines.join('\n'))})],
    registry: PrintFieldRegistry(const [
      PrintFieldDefinition(
        id: 'report',
        group: 'pos',
        type: PrintFieldType.text,
        labelKey: PosKeys.shiftHistoryDetail,
        required: true,
      ),
    ]),
  );
}
