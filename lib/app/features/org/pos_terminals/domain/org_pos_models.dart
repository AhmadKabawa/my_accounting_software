import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:equatable/equatable.dart';

enum OrgPosTab { terminals, cashiers }

enum OrgPosSort { name, code, employeeName, username }

enum OrgPosStatus { active, inactive, assigned, unassigned, noAccount }

enum OrgPosAssignment { assign, remove, makeDefault }

class OrgPosQuery extends Equatable implements PagedQuery<OrgPosQuery> {
  const OrgPosQuery({
    this.terminal,
    this.search = '',
    this.status,
    this.page = 1,
    this.pageSize = 25,
    this.sort = const SortCriteria.single(OrgPosSort.name),
  });

  final OrgPosReference<int>? terminal;
  final OrgPosStatus? status;
  final SortCriteria<OrgPosSort> sort;
  @override
  final String search;
  @override
  final int page;
  @override
  final int pageSize;

  OrgPosQuery copyWith({
    OrgPosReference<int>? terminal,
    String? search,
    OrgPosStatus? status,
    bool clearStatus = false,
    int? page,
    int? pageSize,
    SortCriteria<OrgPosSort>? sort,
  }) => OrgPosQuery(
    terminal: terminal ?? this.terminal,
    search: search ?? this.search,
    status: clearStatus ? null : status ?? this.status,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    sort: sort ?? this.sort,
  );

  @override
  bool get hasActiveFilters => status != null || search.isNotEmpty;

  @override
  OrgPosQuery cleared() => copyWith(search: '', clearStatus: true, page: 1);

  @override
  OrgPosQuery withPage(int value) => copyWith(page: value);

  @override
  OrgPosQuery withSearch(String value) => copyWith(search: value, page: 1);

  @override
  List<Object?> get props => [terminal, search, status, page, pageSize, sort];
}

class OrgPosReference<T> extends Equatable {
  const OrgPosReference(this.id, this.name, [this.code]);

  final T id;
  final String name;
  final String? code;

  @override
  List<Object?> get props => [id, name, code];
}

sealed class OrgPosRow {
  const OrgPosRow();

  Object get id;
  String get label;
}

class OrgPosTerminal extends OrgPosRow {
  const OrgPosTerminal({
    required this.id,
    required this.name,
    required this.code,
    required this.active,
    required this.hasOpenShift,
    this.cashbox,
    this.warehouse,
    this.bank,
  });

  @override
  final int id;
  final String name;
  final String code;
  final bool active;
  final bool hasOpenShift;
  final OrgPosReference<int>? cashbox;
  final OrgPosReference<int>? warehouse;
  final OrgPosReference<int>? bank;

  @override
  String get label => name;

  OrgPosReference<int> get reference => OrgPosReference(id, name, code);
}

class OrgPosCashier extends OrgPosRow {
  const OrgPosCashier({
    required this.employeeId,
    required this.employeeName,
    required this.assigned,
    required this.isDefault,
    required this.accountActive,
    required this.canAssign,
    required this.canManageAssignment,
    required this.hasOpenShift,
    this.userId,
    this.username,
  });

  final int employeeId;
  final String employeeName;
  final String? userId;
  final String? username;
  final bool assigned;
  final bool isDefault;
  final bool accountActive;
  final bool canAssign;
  final bool canManageAssignment;
  final bool hasOpenShift;

  @override
  Object get id => userId ?? employeeId;

  @override
  String get label => username ?? employeeName;
}

class OrgPosPage {
  const OrgPosPage(this.rows, this.counts);

  final PaginatedResult<OrgPosRow> rows;
  final Map<OrgPosStatus, int> counts;
}

class OrgPosDraft extends Equatable {
  const OrgPosDraft({
    this.name = '',
    this.code = '',
    this.cashbox,
    this.warehouse,
    this.bank,
    this.initialUser,
  });

  factory OrgPosDraft.fromTerminal(OrgPosTerminal row) => OrgPosDraft(
    name: row.name,
    code: row.code,
    cashbox: row.cashbox,
    warehouse: row.warehouse,
    bank: row.bank,
  );

  final String name;
  final String code;
  final OrgPosReference<int>? cashbox;
  final OrgPosReference<int>? warehouse;
  final OrgPosReference<int>? bank;
  final OrgPosReference<String>? initialUser;

  OrgPosDraft copyWith({
    String? name,
    String? code,
    OrgPosReference<int>? cashbox,
    OrgPosReference<int>? warehouse,
    OrgPosReference<int>? bank,
    bool clearBank = false,
    OrgPosReference<String>? initialUser,
    bool clearInitialUser = false,
  }) => OrgPosDraft(
    name: name ?? this.name,
    code: code ?? this.code,
    cashbox: cashbox ?? this.cashbox,
    warehouse: warehouse ?? this.warehouse,
    bank: clearBank ? null : bank ?? this.bank,
    initialUser: clearInitialUser ? null : initialUser ?? this.initialUser,
  );

  bool get validIdentity =>
      name.trim().isNotEmpty &&
      name.trim().runes.length <= 100 &&
      code.trim().isNotEmpty &&
      code.trim().runes.length <= 50;

  bool get canSave => validIdentity && cashbox != null && warehouse != null;

  @override
  List<Object?> get props => [
    name.trim(),
    code.trim(),
    cashbox?.id,
    warehouse?.id,
    bank?.id,
    initialUser?.id,
  ];
}
