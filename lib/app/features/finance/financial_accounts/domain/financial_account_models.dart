import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

enum FinancialAccountType {
  cash('CASH'),
  bank('BANK');

  const FinancialAccountType(this.code);
  final String code;
  static FinancialAccountType parse(String code) =>
      values.firstWhere((value) => value.code == code);
}

enum FinancialAccountSort { name, type }

class FinancialAccountQuery extends Equatable
    implements PagedQuery<FinancialAccountQuery> {
  const FinancialAccountQuery({
    this.search = '',
    this.page = 1,
    this.pageSize = 25,
    this.active,
    this.type,
    this.sort = const SortCriteria.single(FinancialAccountSort.name),
  });
  @override
  final String search;
  @override
  final int page;
  @override
  final int pageSize;
  final bool? active;
  final FinancialAccountType? type;
  final SortCriteria<FinancialAccountSort> sort;

  FinancialAccountQuery copyWith({
    String? search,
    int? page,
    int? pageSize,
    bool? active,
    bool clearActive = false,
    FinancialAccountType? type,
    bool clearType = false,
    SortCriteria<FinancialAccountSort>? sort,
  }) => FinancialAccountQuery(
    search: search ?? this.search,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    active: clearActive ? null : active ?? this.active,
    type: clearType ? null : type ?? this.type,
    sort: sort ?? this.sort,
  );

  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || active != null || type != null;
  @override
  FinancialAccountQuery withSearch(String value) =>
      copyWith(search: value, page: 1);
  @override
  FinancialAccountQuery withPage(int value) => copyWith(page: value);
  @override
  FinancialAccountQuery cleared() =>
      copyWith(search: '', page: 1, clearType: true, clearActive: true);
  @override
  List<Object?> get props => [search, page, pageSize, active, type, sort];
}

class FinancialReference extends Equatable {
  const FinancialReference({
    required this.id,
    required this.name,
    this.code,
  });
  final int id;
  final String name;
  final String? code;
  @override
  List<Object?> get props => [id, name, code];
}

class FinancialSource extends Equatable {
  const FinancialSource({
    required this.id,
    required this.type,
    required this.name,
    required this.currencyId,
    this.branchId,
    this.currency,
    this.branch,
    this.code,
  });
  final int id;
  final FinancialAccountType type;
  final String name;
  final String? code;
  final int currencyId;
  final int? branchId;
  final FinancialReference? currency;
  final FinancialReference? branch;

  bool get isValid => id > 0 && currencyId > 0 &&
      (branchId == null || branchId! > 0) &&
      (type == FinancialAccountType.bank || branchId != null);

  bool sameSource(FinancialSource other) =>
      id == other.id && type == other.type &&
      currencyId == other.currencyId && branchId == other.branchId;

  @override
  List<Object?> get props => [
    id, type, name, code, currencyId, branchId, currency, branch,
  ];
}

class FinancialAccountDraft extends Equatable {
  const FinancialAccountDraft({
    required this.name,
    required this.source,
    this.glAccountId,
  });
  final String name;
  final FinancialSource source;
  final int? glAccountId;

  bool get isValid => name.trim().isNotEmpty && name.trim().length <= 150 &&
      source.isValid && (glAccountId == null || glAccountId! > 0);

  @override
  List<Object?> get props => [name, source, glAccountId];
}

class FinancialAccount extends Equatable {
  const FinancialAccount({
    required this.id,
    required this.draft,
    required this.active,
    this.glAccount,
  });
  final int id;
  final FinancialAccountDraft draft;
  final bool active;
  final FinancialReference? glAccount;

  @override
  List<Object?> get props => [id, draft, active, glAccount];
}

class FinancialAccountBalance extends Equatable {
  const FinancialAccountBalance({
    required this.accountId,
    required this.balance,
    required this.currencyCode,
    required this.totalIn,
    required this.totalOut,
  });
  final int accountId;
  final Money balance;
  final String currencyCode;
  final Money totalIn;
  final Money totalOut;

  @override
  List<Object?> get props => [
    accountId, balance, currencyCode, totalIn, totalOut,
  ];
}

