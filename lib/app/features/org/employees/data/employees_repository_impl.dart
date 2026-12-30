import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/org/employees/domain/employee.dart';

import '../domain/employees_repository.dart';

part 'employee_payload.part.dart';

class EmployeesRepositoryImpl implements EmployeesRepository {
  const EmployeesRepositoryImpl(this.api);
  final IApiClient api;
  static const employees = AppEndpoint('/rest/v1/employees');
  static const parties = AppEndpoint('/rest/v1/parties');
  static const fields =
      'id,party_id,employee_code,job_title,branch_id,hire_date,is_active,updated_at,'
      'party:parties(id,name,phone,updated_at),branch:branches(name)';
  static const partyFields = 'id,name,phone,updated_at';

  static EmployeeParty party(Map<String, dynamic> j) => EmployeeParty(
    id: j['id'] as int,
    name: j['name'] as String,
    phone: j['phone'] as String?,
    updatedAt: j['updated_at'] as String?,
  );
  static Employee decode(Map<String, dynamic> j) => Employee(
    id: j['id'] as int,
    partyId: j['party_id'] as int,
    active: j['is_active'] as bool,
    code: j['employee_code'] as String?,
    job: j['job_title'] as String?,
    branch: j['branch_id'] as int?,
    branchName: (j['branch'] as Map?)?['name'] as String?,
    hireDate: j['hire_date'] == null
        ? null
        : DateTime.parse(j['hire_date'] as String),
    updatedAt: j['updated_at'] as String?,
    party: j['party'] == null
        ? null
        : party(Map<String, dynamic>.from(j['party'] as Map)),
  );

  @override
  Future<Either<Failure, PaginatedResult<Employee>>> list(
    EmployeeQuery query,
    List<int> branches,
  ) async {
    if (branches.isEmpty) return const Left(PermissionFailure());
    return (await api.getPaginated<Employee>(
      employees,
      fromJson: decode,
      queryParameters: listParameters(query, branches),
      page: query.page,
      limit: query.pageSize,
    )).toEither();
  }

  static Map<String, dynamic> listParameters(
    EmployeeQuery query,
    List<int> branches,
  ) {
    final branchScope =
        '(branch_id.in.(${branches.join(',')}),branch_id.is.null)';
    final term = PostgrestValue.escapeLike(query.search.trim());
    final sort = switch (query.sort) {
      EmployeeSort.code => 'employee_code',
      EmployeeSort.name => 'party(name)',
    };
    final order = query.ascending ? 'asc' : 'desc';
    return {
      'select': term.isEmpty ? fields : '$fields,party_search:parties()',
      'order': '$sort.$order.nullslast,id.asc',
      if (term.isEmpty)
        'or': branchScope
      else ...{
        'party_search.name': 'ilike."*$term*"',
        'and':
            '(or$branchScope,or(employee_code.ilike."*$term*",party_search.not.is.null))',
      },
      if (query.active != null) 'is_active': 'eq.${query.active}',
    };
  }

  @override
  Future<Either<Failure, List<EmployeeParty>>> availableParties() async {
    final rows = <EmployeeParty>[];
    for (var page = 1; ; page++) {
      final result = await api.getPaginated<EmployeeParty>(
        parties,
        fromJson: party,
        queryParameters: {
          'select': '$partyFields,employees(id)',
          'employees': 'is.null',
          'party_type': 'eq.PERSON',
          'is_active': 'eq.true',
          'order': 'name.asc,id.asc',
        },
        page: page,
        limit: 100,
      );
      switch (result) {
        case ApiFailure<PaginatedResult<EmployeeParty>>():
          return result.toEither().map((_) => rows);
        case ApiSuccess<PaginatedResult<EmployeeParty>>(:final data):
          rows.addAll(data.items);
          if (!data.hasNextPage) return Right(List.unmodifiable(rows));
      }
    }
  }

  Options get _returnRow =>
      Options(headers: {'Prefer': 'return=representation'});
  T _single<T>(List<dynamic> rows, T Function(Map<String, dynamic>) read) =>
      read(Map<String, dynamic>.from(rows.single as Map));

  Future<Either<Failure, EmployeeParty>> updateParty(
    EmployeeParty original,
    Map<String, Object?> fields,
  ) async => (await api.patch<EmployeeParty>(
    parties,
    data: fields,
    queryParameters: {
      'id': 'eq.${original.id}',
      'select': partyFields,
      if (original.updatedAt != null) 'updated_at': 'eq.${original.updatedAt}',
    },
    options: _returnRow,
    fromJsonList: (rows) => _single(rows, party),
  )).toEither();

  Future<Either<Failure, Employee>> _updateEmployee(
    EmployeeDraft draft,
    Employee original,
  ) async => (await api.patch<Employee>(
    employees,
    data: draft.workFields,
    queryParameters: {
      'id': 'eq.${original.id}',
      'select': fields,
      if (original.updatedAt != null) 'updated_at': 'eq.${original.updatedAt}',
    },
    options: _returnRow,
    fromJsonList: (rows) => _single(rows, decode),
  )).toEither();

  static const create = AppEndpoint('/rest/v1/rpc/create_employee_atomic');

  static EmployeeCreateIssue? _issue(ApiException error) =>
      switch ((error.errorCode, error.details)) {
        ('ERP16', _) => EmployeeCreateIssue.denied,
        ('ERP22', 'EMPLOYEE_DUPLICATE') => EmployeeCreateIssue.duplicate,
        ('ERP22', 'EMPLOYEE_PARTY_INELIGIBLE') =>
          EmployeeCreateIssue.partyIneligible,
        ('ERP22', 'EMPLOYEE_REQUEST_CONFLICT') =>
          EmployeeCreateIssue.requestConflict,
        ('ERP22', 'EMPLOYEE_INVALID') => EmployeeCreateIssue.invalid,
        _ => null,
      };

  @override
  Future<EmployeeSaveResult> save(
    EmployeeDraft draft, {
    Employee? original,
    required bool Function() authorized,
  }) async {
    if (!authorized())
      return const EmployeeSaveResult(failure: PermissionFailure());
    if (original != null) return _edit(draft, original, authorized);

    final result = await api.post<int>(
      create,
      data: draft.createFields,
      fromJson: (json) => json['employee_id'] as int,
    );
    switch (result) {
      case ApiFailure<int>(:final exception):
        final issue = exception is ApiException ? _issue(exception) : null;
        return EmployeeSaveResult(
          createIssue: issue,
          failure: ExceptionMapper.map(exception),
        );
      case ApiSuccess<int>(data: final id):
        // Both first delivery and replay identify the same committed row.
        if (!authorized()) return EmployeeSaveResult(createdId: id);
        final read = await api.get<Employee>(
          employees,
          queryParameters: {'select': fields, 'id': 'eq.$id'},
          fromJsonList: (rows) => _single(rows, decode),
        );
        return EmployeeSaveResult(
          createdId: id,
          employee: read is ApiSuccess<Employee> ? read.data : null,
        );
    }
  }

  Future<EmployeeSaveResult> _edit(
    EmployeeDraft draft,
    Employee original,
    bool Function() authorized,
  ) async {
    final person = original.party;
    if (person == null)
      return const EmployeeSaveResult(failure: PermissionFailure());
    EmployeeParty? changed;
    if (person.name != draft.name.trim() ||
        person.phone != draft.phone?.trim()) {
      final result = await updateParty(person, draft.personFields);
      final error = result.fold((f) => f, (_) => null);
      if (error != null) return EmployeeSaveResult(failure: error);
      changed = result.fold((_) => null, (p) => p);
    }
    if (!authorized())
      return const EmployeeSaveResult(failure: PermissionFailure());
    final result = await _updateEmployee(draft, original);
    final error = result.fold((f) => f, (_) => null);
    if (error == null)
      return EmployeeSaveResult(employee: result.fold((_) => null, (e) => e));
    if (changed != null && authorized()) {
      final restored = await updateParty(changed, {
        'name': person.name,
        'phone': person.phone,
      });
      if (restored.isLeft())
        return EmployeeSaveResult(failure: error, retainedPartyId: person.id);
    }
    return EmployeeSaveResult(failure: error);
  }
}
