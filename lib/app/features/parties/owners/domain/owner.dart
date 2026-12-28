import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';

enum OwnerSort { name, percentage }

class OwnerQuery extends Equatable implements PagedQuery<OwnerQuery> {
  const OwnerQuery({
    this.search = '',
    this.page = 1,
    this.pageSize = 25,
    this.active,
    this.sort = OwnerSort.name,
    this.ascending = true,
  });

  @override
  final String search;
  @override
  final int page, pageSize;
  final bool? active;
  final OwnerSort sort;
  final bool ascending;

  OwnerQuery copyWith({
    String? search,
    int? page,
    int? pageSize,
    bool? active,
    bool clearActive = false,
    OwnerSort? sort,
    bool? ascending,
  }) => OwnerQuery(
    search: search ?? this.search,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    active: clearActive ? null : active ?? this.active,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
  );

  @override
  bool get hasActiveFilters => search.trim().isNotEmpty || active != null;
  @override
  OwnerQuery withSearch(String value) => copyWith(search: value, page: 1);
  @override
  OwnerQuery withPage(int value) => copyWith(page: value);
  @override
  OwnerQuery cleared() => copyWith(search: '', page: 1, clearActive: true);
  @override
  List<Object?> get props => [search, page, pageSize, active, sort, ascending];
}

class OwnerDraft extends Equatable {
  const OwnerDraft({
    required this.partyId,
    this.percentage,
    this.active = true,
  });

  final int partyId;
  final Decimal? percentage;
  final bool active;

  bool get isValid => partyId > 0 && validPercentage(percentage);

  static bool validPercentage(Decimal? value) {
    if (value == null) return true;
    return value >= Decimal.zero &&
        value <= Decimal.fromInt(100) &&
        value == value.round(scale: 4);
  }

  @override
  List<Object?> get props => [partyId, percentage, active];
}

class Owner extends Equatable {
  const Owner({
    required this.id,
    required this.draft,
    required this.updatedAt,
    this.party,
  });

  final int id;
  final OwnerDraft draft;
  final String updatedAt;
  // RLS can hide the independent party relation without hiding the role.
  final PartyIdentity? party;

  @override
  List<Object?> get props => [id, draft, updatedAt, party];
}
