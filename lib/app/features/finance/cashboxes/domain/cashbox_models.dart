import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

enum CashboxSort { name, branch, currencyCode }

class CashboxQuery extends Equatable implements PagedQuery<CashboxQuery> {
  const CashboxQuery({
    this.search = '',
    this.page = 1,
    this.pageSize = 25,
    this.active,
    this.branchId,
    this.currencyId,
    this.sort = const SortCriteria.single(CashboxSort.name),
  });
  @override
  final String search;
  @override
  final int page;
  @override
  final int pageSize;
  final bool? active;
  final int? branchId;
  final int? currencyId;
  final SortCriteria<CashboxSort> sort;

  CashboxQuery copyWith({
    String? search,
    int? page,
    int? pageSize,
    bool? active,
    bool clearActive = false,
    int? branchId,
    bool clearBranch = false,
    int? currencyId,
    bool clearCurrency = false,
    SortCriteria<CashboxSort>? sort,
  }) => CashboxQuery(
    search: search ?? this.search,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    active: clearActive ? null : active ?? this.active,
    branchId: clearBranch ? null : branchId ?? this.branchId,
    currencyId: clearCurrency ? null : currencyId ?? this.currencyId,
    sort: sort ?? this.sort,
  );

  @override
  bool get hasActiveFilters =>
      search.isNotEmpty ||
      active != null ||
      branchId != null ||
      currencyId != null;

  @override
  CashboxQuery withSearch(String value) => copyWith(search: value, page: 1);

  @override
  CashboxQuery withPage(int value) => copyWith(page: value);

  @override
  CashboxQuery cleared() => copyWith(
    search: '',
    page: 1,
    clearActive: true,
    clearBranch: true,
    clearCurrency: true,
  );

  @override
  List<Object?> get props => [
    search,
    page,
    pageSize,
    active,
    branchId,
    currencyId,
    sort,
  ];
}

class CashboxReference extends Equatable {
  const CashboxReference({required this.id, required this.name, this.code});
  final int id;
  final String name;
  final String? code;

  @override
  List<Object?> get props => [id, name, code];
}

enum CashboxReferenceKind { branch, currency }

class CashboxDraft extends Equatable {
  const CashboxDraft({
    required this.branchId,
    required this.name,
    required this.code,
  });
  final int branchId;
  final String name;
  final String code;

  bool get isValid =>
      branchId > 0 &&
      name.trim().isNotEmpty &&
      name.trim().length <= 100 &&
      code.trim().isNotEmpty &&
      code.trim().length <= 50;

  @override
  List<Object?> get props => [branchId, name, code];
}

class Cashbox extends Equatable {
  const Cashbox({
    required this.id,
    required this.draft,
    required this.active,
    this.branch,
  });
  final int id;
  final CashboxDraft draft;
  final bool active;
  final CashboxReference? branch;

  @override
  List<Object?> get props => [id, draft, active, branch];
}

class CashboxCurrency extends Equatable {
  const CashboxCurrency({
    required this.id,
    required this.cashboxId,
    required this.currencyId,
    required this.active,
    this.currency,
  });
  final int id;
  final int cashboxId;
  final int currencyId;
  final bool active;
  final CashboxReference? currency;

  @override
  List<Object?> get props => [id, cashboxId, currencyId, active, currency];
}
