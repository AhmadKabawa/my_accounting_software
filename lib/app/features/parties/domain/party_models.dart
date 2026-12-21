import 'package:accounting_software/app/features/parties/domain/party_children.dart';
import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

enum PartyKind { supplier, customer }

enum PartyType {
  person('PERSON'),
  company('COMPANY');

  const PartyType(this.code);
  final String code;
  static PartyType parse(String code) =>
      values.firstWhere((value) => value.code == code);
}

enum PartySort { partyName, roleCode }

/// Relative to the company, independently per currency (A-76).
enum PartyBalanceFilter { all, owes, owed }

enum PartyStatusFilter { all, active, inactive }

class PartyQuery extends Equatable implements PagedQuery<PartyQuery> {
  const PartyQuery({
    this.search = '',
    this.active,
    this.balanceFilter = PartyBalanceFilter.all,
    this.page = 1,
    this.pageSize = 25,
    this.sort = const SortCriteria.single(PartySort.partyName),
  });
  final String search;
  final bool? active;
  final PartyBalanceFilter balanceFilter;
  final int page;
  final int pageSize;
  final SortCriteria<PartySort> sort;

  PartyQuery copyWith({
    String? search,
    bool? active,
    bool clearActive = false,
    PartyBalanceFilter? balanceFilter,
    int? page,
    int? pageSize,
    SortCriteria<PartySort>? sort,
  }) => PartyQuery(
    search: search ?? this.search,
    active: clearActive ? null : active ?? this.active,
    balanceFilter: balanceFilter ?? this.balanceFilter,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    sort: sort ?? this.sort,
  );

  @override
  bool get hasActiveFilters => search.isNotEmpty || active != null || balanceFilter != PartyBalanceFilter.all;
  @override
  PartyQuery withSearch(String value) => copyWith(search: value, page: 1);
  @override
  PartyQuery withPage(int value) => copyWith(page: value);
  @override
  PartyQuery cleared() => copyWith(search: '', page: 1, clearActive: true, balanceFilter: PartyBalanceFilter.all);
  @override
  List<Object?> get props => [search, active, balanceFilter, page, pageSize, sort];
}

class PartyDraft extends Equatable {
  const PartyDraft({
    required this.type,
    required this.name,
    this.phone,
    this.whatsapp,
    this.email,
    this.address,
  });
  final PartyType type;
  final String name;
  final String? phone;
  final String? whatsapp;
  final String? email;
  final String? address;

  bool get isValid =>
      name.trim().isNotEmpty &&
      name.trim().length <= 200 &&
      validPartyText(phone, 50) &&
      validPartyText(whatsapp, 50) &&
      validPartyText(email, 150) &&
      validPartyText(address, 1000);

  @override
  List<Object?> get props => [type, name, phone, whatsapp, email, address];
}

class PartyIdentity extends Equatable {
  const PartyIdentity({
    required this.id,
    required this.draft,
    required this.active,
    this.code,
    this.updatedAt,
  });
  final String? updatedAt;
  final int id;
  final PartyDraft draft;
  final bool active;
  final String? code;

  @override
  List<Object?> get props => [id, draft, active, code, updatedAt];
}

class PartyRoleDraft extends Equatable {
  const PartyRoleDraft({
    required this.kind,
    this.code,
    this.company,
    this.terms,
    this.defaultCurrencyId,
    this.creditLimit,
    this.defaultPriceListId,
  });
  final PartyKind kind;
  final String? code;
  final String? company;
  final int? terms;
  final int? defaultCurrencyId;
  final Money? creditLimit;
  final int? defaultPriceListId;

  bool get isValid {
    if (!validPartyText(code, 50)) return false;
    if (kind == PartyKind.supplier) {
      return validPartyText(company, 200) &&
          (terms == null || terms! >= 0 && terms! <= 3650) &&
          (defaultCurrencyId == null || defaultCurrencyId! > 0) &&
          creditLimit == null && defaultPriceListId == null;
    }
    return company == null && terms == null && defaultCurrencyId == null &&
        (creditLimit == null ||
            !creditLimit!.isNegative &&
            creditLimit!.currencyId > 0 &&
            validCreditPrecision(creditLimit!)) &&
        (defaultPriceListId == null || defaultPriceListId! > 0);
  }

  @override
  List<Object?> get props => [
    kind, code, company, terms, defaultCurrencyId, creditLimit,
    defaultPriceListId,
  ];
}

class PartyRole extends Equatable {
  const PartyRole({
    required this.id,
    required this.partyId,
    required this.draft,
    required this.active,
    this.party,
    this.currency,
    this.priceList,
    this.updatedAt,
  });
  final String? updatedAt;
  final int id;
  final int partyId;
  final PartyRoleDraft draft;
  final bool active;
  final PartyIdentity? party;
  final PartyReference? currency;
  final PartyReference? priceList;

  @override
  List<Object?> get props => [
    id, partyId, draft, active, party, currency, priceList, updatedAt,
  ];
}

class PartySaveRequest extends Equatable {
  const PartySaveRequest({
    required this.role,
    this.partyId,
    this.roleId,
    this.party,
    this.expectedPartyUpdatedAt,
    this.expectedRoleUpdatedAt,
    this.addresses = const [],
  });
  final String? expectedPartyUpdatedAt, expectedRoleUpdatedAt;
  final List<CustomerAddressDraft> addresses;
  final PartyRoleDraft role;
  final int? partyId;
  final int? roleId;
  /// Null means reuse the existing party without writing to it.
  final PartyDraft? party;

  bool get isValid =>
      role.isValid &&
      (partyId == null ? party != null && roleId == null : partyId! > 0) &&
      (roleId == null || roleId! > 0) &&
      (party?.isValid ?? true) &&
      (addresses.isEmpty || role.kind == PartyKind.customer) &&
      addresses.length <= 50 && addresses.every((a) => a.isValid) &&
      addresses.where((a) => a.isDefault).length <= 1;

  @override
  List<Object?> get props => [role, partyId, roleId, party, expectedPartyUpdatedAt, expectedRoleUpdatedAt, addresses];
}

enum PartyReferenceKind { currency, priceList, invoice }

class PartyReference extends Equatable {
  const PartyReference({
    required this.id,
    required this.label,
    this.code,
  });
  final int id;
  final String label;
  final String? code;
  @override
  List<Object?> get props => [id, label, code];
}

bool validPartyText(String? value, int max) =>
    (value?.trim().length ?? 0) <= max;

bool validCreditPrecision(Money money) {
  final parts = money.toPlainString().split('.');
  return parts.first.length <= 16 &&
      (parts.length == 1 || parts.last.length <= 4);
}
