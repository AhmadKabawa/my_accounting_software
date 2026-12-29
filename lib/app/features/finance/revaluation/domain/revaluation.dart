import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';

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
  const RevaluationPosition({
    required this.account,
    required this.party,
    required this.native,
    required this.carrying,
    required this.adjustment,
  });

  final String account;
  final String? party;
  final Money native;
  final Money carrying;
  final Money adjustment;
}

class RevaluationDraft {
  const RevaluationDraft({
    required this.journal,
    required this.reversal,
    required this.date,
    required this.positions,
  });

  final int? journal;
  final int? reversal;
  final DateTime date;
  final List<RevaluationPosition> positions;
}

class RevaluationData {
  const RevaluationData({
    required this.exactCount,
    required this.statusCounts,
    required this.periods,
    required this.draft,
    required this.currencies,
  });

  final int? exactCount;
  final Map<RevaluationStatus, int?> statusCounts;
  final List<RevaluationPeriod> periods;
  final RevaluationDraft? draft;
  final Map<int, CurrencyDisplay> currencies;
}
