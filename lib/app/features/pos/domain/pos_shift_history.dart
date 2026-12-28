import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'pos_models.dart';

final class PosShiftHistoryRecord {
  PosShiftHistoryRecord.fromJson(PosJson json)
    : id = json['pos_session_id'] as int,
      branch = json['branch_id'] as int,
      cashier = json['cashier_username'] as String?,
      terminal = json['terminal_name'] as String,
      status = json['status'] as String,
      opened = DateTime.parse(json['opened_at'] as String),
      closed = DateTime.tryParse(json['closed_at'] as String? ?? ''),
      invoices = json['invoices_count'] as int,
      canViewBalances = json['can_view_balances'] == true;

  final int id, invoices, branch;
  final String? cashier;
  final String terminal, status;
  final DateTime opened;
  final DateTime? closed;
  final bool canViewBalances;
  bool get isOpen => status == 'OPEN';
}

final class PosShiftAmount {
  PosShiftAmount.fromJson(PosJson json)
    : currency = shiftCurrency(json),
      money = Money.parse(json['amount'] as String, json['currency_id'] as int),
      method = json['method'] as String?;

  final CurrencyDisplay currency;
  final Money money;
  final String? method;
}

final class PosShiftReconciliation {
  PosShiftReconciliation.fromJson(PosJson json)
    : currency = shiftCurrency(json),
      counted = Money.parse(
        json['counted'] as String,
        json['currency_id'] as int,
      ),
      expected = Money.parse(
        json['expected'] as String,
        json['currency_id'] as int,
      ),
      difference = Money.parse(
        json['difference'] as String,
        json['currency_id'] as int,
      ),
      date = DateTime.parse(json['count_date'] as String),
      status = json['status'] as String,
      reason = json['reason'] as String?,
      reversal = json['reversal_of_id'] != null;

  final CurrencyDisplay currency;
  final Money counted, expected, difference;
  final DateTime date;
  final String status;
  final String? reason;
  final bool reversal;
}

final class PosShiftDocument {
  PosShiftDocument.fromJson(PosJson json)
    : type = json['type'] as String,
      id = json['id'] as int,
      label = json['label'] as String;

  final String type, label;
  final int id;
}

final class PosClosedShiftDetail {
  PosClosedShiftDetail.fromJson(PosJson json)
    : session = PosShiftHistoryRecord.fromJson(json['session'] as PosJson),
      opening = posRows(json['opening']).map(PosShiftAmount.fromJson).toList(),
      receipts = posRows(
        json['receipts'],
      ).map(PosShiftAmount.fromJson).toList(),
      refunds = posRows(json['returns']).map(PosShiftAmount.fromJson).toList(),
      expenses = posRows(
        json['expenses'],
      ).map(PosShiftAmount.fromJson).toList(),
      reconciliations = posRows(
        json['reconciliations'],
      ).map(PosShiftReconciliation.fromJson).toList(),
      documents = posRows(
        json['documents'],
      ).map(PosShiftDocument.fromJson).toList();

  final PosShiftHistoryRecord session;
  final List<PosShiftAmount> opening, receipts, refunds, expenses;
  final List<PosShiftReconciliation> reconciliations;
  final List<PosShiftDocument> documents;
}

CurrencyDisplay shiftCurrency(PosJson json) => CurrencyDisplay(
  currencyId: json['currency_id'] as int,
  decimalPlaces: json['decimal_places'] as int,
  label: json['currency_code'] as String,
);
