import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:equatable/equatable.dart';

import 'balance_adjustment.dart';

enum AdjustmentSort { date, number, amount, status }

class AdjustmentQuery extends Equatable implements PagedQuery<AdjustmentQuery> {
  const AdjustmentQuery({
    this.search = '',
    this.page = 1,
    this.pageSize = 25,
    this.status,
    this.partyId,
    this.currencyId,
    this.side,
    this.from,
    this.through,
    this.sort = AdjustmentSort.date,
    this.ascending = false,
  });

  @override
  final String search;
  @override
  final int page, pageSize;
  final int? partyId, currencyId;
  final String? status;
  final AdjustmentSide? side;
  final DateTime? from, through;
  final AdjustmentSort sort;
  final bool ascending;

  AdjustmentQuery copyWith({
    String? search,
    int? page,
    int? pageSize,
    String? status,
    int? partyId,
    int? currencyId,
    AdjustmentSide? side,
    DateTime? from,
    DateTime? through,
    AdjustmentSort? sort,
    bool? ascending,
    bool clearStatus = false,
    bool clearParty = false,
    bool clearCurrency = false,
    bool clearSide = false,
    bool clearDate = false,
  }) => AdjustmentQuery(
    search: search ?? this.search,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    status: clearStatus ? null : status ?? this.status,
    partyId: clearParty ? null : partyId ?? this.partyId,
    currencyId: clearCurrency ? null : currencyId ?? this.currencyId,
    side: clearSide ? null : side ?? this.side,
    from: clearDate ? null : from ?? this.from,
    through: clearDate ? null : through ?? this.through,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
  );

  @override
  bool get hasActiveFilters =>
      search.isNotEmpty ||
      status != null ||
      partyId != null ||
      currencyId != null ||
      side != null ||
      from != null ||
      through != null;

  @override
  AdjustmentQuery withSearch(String value) => copyWith(search: value, page: 1);

  @override
  AdjustmentQuery withPage(int value) => copyWith(page: value);

  @override
  AdjustmentQuery cleared() =>
      AdjustmentQuery(pageSize: pageSize, sort: sort, ascending: ascending);

  @override
  List<Object?> get props => [
    search,
    page,
    pageSize,
    status,
    partyId,
    currencyId,
    side,
    from,
    through,
    sort,
    ascending,
  ];
}
