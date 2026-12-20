import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

enum BankSort { name, code, currency }

class BankQuery extends Equatable implements PagedQuery<BankQuery> {
  const BankQuery({
    this.search = '',
    this.page = 1,
    this.pageSize = 25,
    this.active,
    this.currencyId,
    this.sort = const SortCriteria.single(BankSort.name),
  });
  @override
  final String search;
  @override
  final int page;
  @override
  final int pageSize;
  final bool? active;
  final int? currencyId;
  final SortCriteria<BankSort> sort;

  BankQuery copyWith({
    String? search,
    int? page,
    int? pageSize,
    bool? active,
    bool clearActive = false,
    int? currencyId,
    bool clearCurrency = false,
    SortCriteria<BankSort>? sort,
  }) => BankQuery(
    search: search ?? this.search,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    active: clearActive ? null : active ?? this.active,
    currencyId: clearCurrency ? null : currencyId ?? this.currencyId,
    sort: sort ?? this.sort,
  );

  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || active != null || currencyId != null;

  @override
  BankQuery withSearch(String value) => copyWith(search: value, page: 1);

  @override
  BankQuery withPage(int value) => copyWith(page: value);

  @override
  BankQuery cleared() => copyWith(
    search: '',
    page: 1,
    clearActive: true,
    clearCurrency: true,
  );

  @override
  List<Object?> get props => [search, page, pageSize, active, currencyId, sort];
}

class BankDraft extends Equatable {
  const BankDraft({required this.name, this.code});
  final String name;
  final String? code;

  bool get isValid =>
      name.trim().isNotEmpty &&
      name.trim().length <= 150 &&
      (code?.trim().length ?? 0) <= 50;

  @override
  List<Object?> get props => [name, code];
}

class Bank extends Equatable {
  const Bank({required this.id, required this.draft, required this.active});
  final int id;
  final BankDraft draft;
  final bool active;

  @override
  List<Object?> get props => [id, draft, active];
}

enum BankReferenceKind { branch, currency }

class BankReference extends Equatable {
  const BankReference({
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

class BankAccountDraft extends Equatable {
  const BankAccountDraft({
    required this.bankId,
    required this.currencyId,
    required this.name,
    this.branchId,
    this.number,
  });
  final int bankId;
  final int currencyId;
  final String name;
  final int? branchId;
  final String? number;

  bool get isValid =>
      bankId > 0 &&
      currencyId > 0 &&
      (branchId == null || branchId! > 0) &&
      name.trim().isNotEmpty &&
      name.trim().length <= 150 &&
      (number?.trim().length ?? 0) <= 100;

  @override
  List<Object?> get props => [bankId, currencyId, name, branchId, number];
}

class BankAccount extends Equatable {
  const BankAccount({
    required this.id,
    required this.draft,
    required this.active,
    this.branch,
    this.currency,
  });
  final int id;
  final BankAccountDraft draft;
  final bool active;
  final BankReference? branch;
  final BankReference? currency;

  @override
  List<Object?> get props => [id, draft, active, branch, currency];
}

