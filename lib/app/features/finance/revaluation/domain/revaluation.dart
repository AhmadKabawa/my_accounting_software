import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';

enum RevaluationStatus { notStarted, draft, posted, reversed }

enum RevaluationSort { end, name, status }

typedef RevaluationPeriod = ({
  int id,
  String label,
  DateTime end,
  bool canDraft,
  bool canReverse,
  RevaluationStatus? status,
});

class RevaluationPosition {
  RevaluationPosition.fromJson(Map<String, dynamic> json, int base)
    : account = json['name'] as String,
      party = json['party_name'] as String?,
      native = Money.fromRaw(json['native'], json['currency_id'] as int),
      carrying = Money.fromRaw(json['carrying_base'], base),
      adjustment = Money.fromRaw(json['adjustment'], base);

  final String account;
  final String? party;
  final Money native;
  final Money carrying;
  final Money adjustment;
}

class RevaluationDraft {
  RevaluationDraft.fromJson(Map<String, dynamic> json, int base)
    : journal = json['journal_id'] as int?,
      reversal = json['reversal_journal_id'] as int?,
      date = DateTime.parse(json['valued_on'] as String),
      positions = (json['positions'] as List)
          .cast<Map<String, dynamic>>()
          .map((row) => RevaluationPosition.fromJson(row, base))
          .toList();

  final int? journal;
  final int? reversal;
  final DateTime date;
  final List<RevaluationPosition> positions;
}

class RevaluationData {
  RevaluationData.fromJson(Map<String, dynamic> json)
    : exactCount = json['exact_count'] as int?,
      statusCounts = {
        for (final status in RevaluationStatus.values)
          status: (json['status_counts'] as Map?)?[status.name] as int?,
      },
      periods = [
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
      draft = json['draft'] == null
          ? null
          : RevaluationDraft.fromJson(
              json['draft'] as Map<String, dynamic>,
              json['base'] as int,
            ),
      currencies = {
        for (final row in _rows(json, 'currencies'))
          row['id'] as int: CurrencyDisplay(
            currencyId: row['id'] as int,
            label: row['code'] as String,
            decimalPlaces: row['decimal_places'] as int,
            roundingMethod: MoneyRoundingMethod.fromCode(
              row['rounding_method'] as String,
            ),
          ),
      };

  static List<Map<String, dynamic>> _rows(
    Map<String, dynamic> json,
    String key,
  ) => (json[key] as List).cast<Map<String, dynamic>>();

  final int? exactCount;
  final Map<RevaluationStatus, int?> statusCounts;
  final List<RevaluationPeriod> periods;
  final RevaluationDraft? draft;
  final Map<int, CurrencyDisplay> currencies;
}
