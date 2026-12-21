import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

enum BalanceTab { customers, suppliers, accounts }
enum BalanceSort { name, currency }

class BalanceQuery extends Equatable implements PagedQuery<BalanceQuery> {
  const BalanceQuery({
    this.tab = BalanceTab.customers,
    this.search = '',
    this.currencyId,
    this.branchId,
    this.page = 1,
    this.pageSize = 25,
    this.sort = BalanceSort.name,
    this.ascending = true,
  });

  final BalanceTab tab;
  final String search;
  final int? currencyId;
  /// Null = all accessible holdings; zero = general; -1 = source anomaly.
  final int? branchId;
  final int page, pageSize;
  final BalanceSort sort;
  final bool ascending;

  BalanceQuery copyWith({
    BalanceTab? tab, String? search, int? currencyId, bool clearCurrency = false,
    int? branchId, bool clearBranch = false, int? page, int? pageSize,
    BalanceSort? sort, bool? ascending,
  }) => BalanceQuery(
    tab: tab ?? this.tab, search: search ?? this.search,
    currencyId: clearCurrency ? null : currencyId ?? this.currencyId,
    branchId: clearBranch ? null : branchId ?? this.branchId,
    page: page ?? this.page, pageSize: pageSize ?? this.pageSize,
    sort: sort ?? this.sort, ascending: ascending ?? this.ascending,
  );

  @override
  bool get hasActiveFilters => search.isNotEmpty || currencyId != null || branchId != null;
  @override
  BalanceQuery withSearch(String value) => copyWith(search: value, page: 1);
  @override
  BalanceQuery withPage(int value) => copyWith(page: value);
  @override
  BalanceQuery cleared() => copyWith(search: '', clearCurrency: true,
    clearBranch: true, page: 1);
  @override
  List<Object?> get props => [tab, search, currencyId, branchId, page, pageSize, sort, ascending];
}

class BalanceRow extends Equatable {
  const BalanceRow({
    required this.id, required this.name, required this.currencyId,
    required this.currencyCode, required this.type, required this.isAccount,
    this.branchId, this.incoming, this.outgoing, this.net, this.lastDate,
    this.active,
  });
  final int id, currencyId;
  final String? name, currencyCode, type;
  final bool isAccount;
  final int? branchId;
  final Money? incoming, outgoing, net;
  final DateTime? lastDate;
  final bool? active;
  Object get identity => (isAccount, id, currencyId, branchId);
  @override
  List<Object?> get props => [identity, name, currencyCode, type, incoming,
    outgoing, net, lastDate, active];
}
