import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

enum ReportType { sales, valuation, profit }
enum ReportSort { dimension, currency }

class ReportQuery extends Equatable implements PagedQuery<ReportQuery> {
  const ReportQuery({
    required this.from, required this.through, this.type = ReportType.sales,
    this.branchId, this.warehouseId, this.cashier = '', this.search = '',
    this.page = 1, this.pageSize = 25,
    this.sort = ReportSort.dimension, this.ascending = true,
  });

  factory ReportQuery.initial(DateTime today, int? branchId) {
    final through = DateTime.utc(today.year, today.month, today.day);
    return ReportQuery(
      from: through.subtract(const Duration(days: 29)),
      through: through,
      branchId: branchId,
    );
  }

  final DateTime from, through;
  final ReportType type;
  final int? branchId, warehouseId;
  final String cashier;
  @override
  final String search;
  @override
  final int page, pageSize;
  final ReportSort sort;
  final bool ascending;

  bool get isValuation => type == ReportType.valuation;
  bool get valid => page > 0 && pageSize >= 1 && pageSize <= 100 &&
      search.length <= 100 && cashier.length <= 100 &&
      (isValuation || (!through.isBefore(from) &&
          through.difference(from).inDays <= 366));

  ReportQuery copyWith({
    DateTime? from, DateTime? through, ReportType? type,
    int? branchId, bool clearBranch = false, int? warehouseId,
    bool clearWarehouse = false, String? cashier, String? search,
    int? page, int? pageSize, ReportSort? sort, bool? ascending,
  }) => ReportQuery(
    from: from ?? this.from, through: through ?? this.through,
    type: type ?? this.type,
    branchId: clearBranch ? null : branchId ?? this.branchId,
    warehouseId: clearWarehouse ? null : warehouseId ?? this.warehouseId,
    cashier: cashier ?? this.cashier, search: search ?? this.search,
    page: page ?? this.page, pageSize: pageSize ?? this.pageSize,
    sort: sort ?? this.sort, ascending: ascending ?? this.ascending,
  );

  ReportQuery forType(ReportType value) => copyWith(
    type: value, page: 1, clearWarehouse: true, cashier: '', search: '',
  );

  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || cashier.isNotEmpty || branchId != null || warehouseId != null;
  @override
  ReportQuery withSearch(String value) => copyWith(search: value, page: 1);
  @override
  ReportQuery withPage(int value) => copyWith(page: value);
  @override
  ReportQuery cleared() => copyWith(
    page: 1, search: '', cashier: '', clearBranch: true, clearWarehouse: true,
  );
  @override
  List<Object?> get props => [from, through, type, branchId, warehouseId,
    cashier, search, page, pageSize, sort, ascending];
}
