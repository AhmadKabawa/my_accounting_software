import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';

class ReportRow extends Equatable {
  const ReportRow({
    this.day, this.branchId, this.branchName, this.warehouseId,
    this.warehouseName, this.cashierId, this.cashierName,
    this.currencyId, this.currencyCode, this.gross, this.refunds,
    this.net, this.cost, this.profit, this.valuation, required this.incomplete,
  });

  final DateTime? day;
  final int? branchId, warehouseId, currencyId;
  final String? branchName, warehouseName, cashierId, cashierName, currencyCode;
  final Money? gross, refunds, net, cost, profit, valuation;
  final int incomplete;

  Object get identity => (day, branchId, warehouseId, cashierId, currencyId);
  String get dimension => warehouseName ?? branchName ?? (warehouseId ?? branchId)?.toString() ?? '';
  @override
  List<Object?> get props => [identity, branchName, warehouseName, cashierName,
    currencyCode, gross, refunds, net, cost, profit, valuation, incomplete];
}

class ReportPageResult extends PaginatedResult<ReportRow> {
  const ReportPageResult({
    required super.items, required super.totalCount, required super.currentPage,
    required super.totalPages, required this.incompleteCount,
  });
  final int incompleteCount;
  @override
  List<Object?> get props => [...super.props, incompleteCount];
}
