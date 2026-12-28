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

/// History projection; unlike the live cashier account view, it needs no
/// account ID. The server decides whether the amounts may be returned.
final class PosHistoryBalanceLine {
  const PosHistoryBalanceLine({
    required this.currencyCode,
    required this.paymentMethod,
    required this.opening,
    required this.receipts,
    required this.payouts,
    required this.changeGiven,
    required this.expected,
  });
  final String currencyCode;
  final String? paymentMethod;
  final Money opening, receipts, payouts, changeGiven, expected;
}

typedef PosShiftHistoryDetail = ({
  PosShiftHistoryRecord session,
  PosClosedShiftDetail? closed,
  List<PosHistoryBalanceLine>? live,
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
