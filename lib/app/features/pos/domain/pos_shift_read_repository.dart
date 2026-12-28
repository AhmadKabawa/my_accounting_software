import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';

import 'pos_list_query.dart';
import 'pos_read_records.dart';
import 'pos_shift_history.dart';

typedef PosReadPage<T> = ({PaginatedResult<T> page, List<int> counts});

enum PosShiftOptionKind { cashier, terminal }

final class PosShiftOption {
  const PosShiftOption({required this.id, required this.label});
  final String id, label;
}

typedef PosShiftOptionsPage = ({List<PosShiftOption> rows, int totalCount});

/// Account rows from the authorized, non-closing X snapshot.
final class PosHistoryBalanceLine {
  const PosHistoryBalanceLine({
    required this.accountId,
    required this.currencyCode,
    required this.paymentMethod,
    required this.opening,
    required this.receipts,
    required this.payouts,
    required this.changeGiven,
    required this.expected,
  });
  final int accountId;
  final String currencyCode;
  final String? paymentMethod;
  final Money opening, receipts, payouts, changeGiven, expected;
}

final class PosHistoryBalances {
  const PosHistoryBalances({
    required this.sessionId,
    required this.asOf,
    required this.lines,
  });

  final int sessionId;
  final DateTime asOf;
  final List<PosHistoryBalanceLine> lines;
}

typedef PosShiftHistoryDetail = ({
  PosShiftHistoryRecord session,
  PosClosedShiftDetail? closed,
  PosHistoryBalances? live,
});

/// Presentation consumes typed projections only. RPC names, parameter maps,
/// and transport decoding remain in the Data implementation.
abstract interface class PosShiftReadRepository {
  Future<PosReadPage<PosShiftExpenseRecord>> shiftExpenses(
    int session,
    PosListQuery query,
  );
  Future<PosReadPage<PosShiftHistoryRecord>> shiftHistory(PosListQuery query);
  Future<PosShiftOptionsPage> shiftHistoryOptions(
    PosShiftOptionKind kind,
    String search,
    int offset,
  );
  Future<PosShiftHistoryDetail> shiftHistoryDetail(int session);
}
