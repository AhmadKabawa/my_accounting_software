import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';

class EmployeeParty {
  const EmployeeParty({
    required this.id,
    required this.name,
    this.phone,
    this.updatedAt,
  });
  final int id;
  final String name;
  final String? phone, updatedAt;
}

class Employee {
  const Employee({
    required this.id,
    required this.partyId,
    required this.active,
    this.party,
    this.code,
    this.job,
    this.branch,
    this.branchName,
    this.hireDate,
    this.updatedAt,
  });
  final int id, partyId;
  final EmployeeParty? party;
  final String? code, job, branchName, updatedAt;
  final int? branch;
  final DateTime? hireDate;
  final bool active;
}

class EmployeeDraft {
  const EmployeeDraft({
    required this.name,
    required this.branch,
    required this.active,
    this.phone,
    this.code,
    this.job,
    this.hireDate,
    this.linkPartyId,
  });
  final String name;
  final String? phone, code, job;
  final int branch;
  final int? linkPartyId;
  final DateTime? hireDate;
  final bool active;
  Map<String, Object?> get personFields => {
    'name': name.trim(),
    'phone': phone?.trim(),
  };
  Map<String, Object?> get workFields => {
    'employee_code': code?.trim(),
    'job_title': job?.trim(),
    'branch_id': branch,
    'hire_date': hireDate == null ? null : DateOnly.toApiString(hireDate!),
    'is_active': active,
  };
}

class EmployeeSaveResult {
  const EmployeeSaveResult({this.employee, this.failure, this.retainedPartyId});
  final Employee? employee;
  final Failure? failure;

  /// A newly created party whose cleanup could not safely be confirmed.
  /// Retain the identity so retries never create another party.
  final int? retainedPartyId;
  bool get succeeded => employee != null && failure == null;
}

enum EmployeeSort { code, name }

class EmployeeQuery extends Equatable implements PagedQuery<EmployeeQuery> {
  const EmployeeQuery({
    this.page = 1,
    this.pageSize = 25,
    this.active,
    this.search = '',
    this.sort = EmployeeSort.code,
    this.ascending = true,
  });

  @override
  final int page, pageSize;
  final bool? active;
  @override
  final String search;
  final EmployeeSort sort;
  final bool ascending;

  @override
  bool get hasActiveFilters => active != null || search.isNotEmpty;

  EmployeeQuery copyWith({
    int? page,
    int? pageSize,
    bool? active,
    bool clearActive = false,
    String? search,
    EmployeeSort? sort,
    bool? ascending,
  }) => EmployeeQuery(
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    active: clearActive ? null : active ?? this.active,
    search: search ?? this.search,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
  );

  @override
  EmployeeQuery withPage(int value) => copyWith(page: value);
  @override
  EmployeeQuery withSearch(String value) => copyWith(search: value, page: 1);
  @override
  EmployeeQuery cleared() => copyWith(clearActive: true, search: '', page: 1);
  @override
  List<Object?> get props => [page, pageSize, active, search, sort, ascending];
}
