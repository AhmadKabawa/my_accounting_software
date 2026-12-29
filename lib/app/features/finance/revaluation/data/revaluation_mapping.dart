import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';

import '../domain/revaluation.dart';

RevaluationData decodeRevaluationData(Map<String, dynamic> json) =>
    RevaluationData(
      exactCount: json['exact_count'] as int?,
      statusCounts: {
        for (final status in RevaluationStatus.values)
          status: (json['status_counts'] as Map?)?[status.name] as int?,
      },
      periods: [
        for (final row in _rows(json, 'periods'))
          (
            id: row['id'] as int,
            label: row['name'] as String,
            end: DateTime.parse(row['end_date'] as String),
            canDraft: row['can_draft'] == true,
            canReverse: row['can_reverse'] == true,
            status: RevaluationStatus.values
                .where((status) => status.name == row['revaluation_status'])
                .firstOrNull,
          ),
      ],
      draft: json['draft'] == null
          ? null
          : _draft(json['draft'] as Map<String, dynamic>, json['base'] as int),
      currencies: {
        for (final row in _rows(json, 'currencies'))
          row['id'] as int: CurrencyDisplay(
            currencyId: row['id'] as int,
            label: row['code'] as String,
            decimalPlaces: row['decimal_places'] as int,
            roundingMethod: MoneyRoundingMethod.fromCode(
              row['rounding_method'] as String,
            ),
          ),
      },
    );

RevaluationDraft _draft(Map<String, dynamic> json, int base) => RevaluationDraft(
  journal: json['journal_id'] as int?,
  reversal: json['reversal_journal_id'] as int?,
  date: DateTime.parse(json['valued_on'] as String),
  positions: [
    for (final row in _rows(json, 'positions'))
      RevaluationPosition(
        account: row['name'] as String,
        party: row['party_name'] as String?,
        native: Money.fromRaw(row['native'], row['currency_id'] as int),
        carrying: Money.fromRaw(row['carrying_base'], base),
        adjustment: Money.fromRaw(row['adjustment'], base),
      ),
  ],
);

List<Map<String, dynamic>> _rows(Map<String, dynamic> json, String key) =>
    (json[key] as List).cast<Map<String, dynamic>>();
