import 'dart:math';

import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import '../domain/employee_keys.dart';
import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/org/employees/domain/employee.dart';

class EmployeesRepository {
  const EmployeesRepository(this.api, {this.newRequest});
  final String Function()? newRequest;
  String newCreationRequest() {
    if (newRequest != null) return newRequest!();
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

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

  Future<Either<Failure, Employee>> writeEmployee(
    EmployeeDraft draft,
    int partyId, {
    required Employee original,
  }) async => (await api.patch<Employee>(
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

  /// Creation is one transaction with caller-scoped idempotency. No direct party
  /// or employee insert, compensation, or replay with a new request ID.
  Future<EmployeeSaveResult> save(
    EmployeeDraft draft, {
    Employee? original,
    required bool Function() authorized,
  }) async {
    if (!authorized()) {
      return const EmployeeSaveResult(failure: PermissionFailure());
    }
    if (original != null) return _edit(draft, original, authorized);
    if (draft.requestId == null ||
        (draft.linkPartyId == null && draft.name.trim().isEmpty)) {
      return const EmployeeSaveResult(failure: ValidationFailure());
    }
    final result = await api.post<Employee>(
      const AppEndpoint('/rest/v1/rpc/create_employee_atomic'),
      data: {
        'p_request': draft.requestId,
        'p_branch': draft.branch,
        'p_party_id': draft.linkPartyId,
        'p_name': draft.linkPartyId == null ? draft.name.trim() : null,
        'p_phone': draft.linkPartyId == null ? draft.phone?.trim() : null,
        'p_employee_code': draft.code?.trim(),
        'p_job_title': draft.job?.trim(),
        'p_hire_date': draft.workFields['hire_date'],
        'p_active': draft.active,
      },
      fromJson: (row) => Employee(
        id: row['employee_id'] as int,
        partyId: row['party_id'] as int,
        active: draft.active,
        branch: draft.branch,
      ),
    );
    return result.when(
      success: (employee) => EmployeeSaveResult(employee: employee),
      failure: (error) {
        if (error is ApiException) {
          final key = switch (error.details) {
            'EMPLOYEE_BRANCH' => EmployeeKeys.noBranch,
            'EMPLOYEE_INVALID' => EmployeeKeys.invalidRequest,
            'EMPLOYEE_REQUEST_CONFLICT' => EmployeeKeys.requestConflict,
            'EMPLOYEE_PARTY_INELIGIBLE' => EmployeeKeys.partyIneligible,
            'EMPLOYEE_DUPLICATE' => EmployeeKeys.duplicate,
            _ => null,
          };
          if (key != null) {
            return EmployeeSaveResult(
              failure: error.errorCode == 'ERP16'
                  ? PermissionFailure(messageKey: key)
                  : ValidationFailure(messageKey: key),
            );
          }
        }
        return EmployeeSaveResult(failure: ExceptionMapper.map(error));
      },
    );
  }

  Future<EmployeeSaveResult> _edit(
    EmployeeDraft draft,
    Employee original,
    bool Function() authorized,
  ) async {
    final person = original.party;
    if (person == null) {
      return const EmployeeSaveResult(failure: PermissionFailure());
    }
    EmployeeParty? changed;
    if (person.name != draft.name.trim() ||
        person.phone != draft.phone?.trim()) {
      final result = await updateParty(person, draft.personFields);
      final error = result.fold((f) => f, (_) => null);
      if (error != null) return EmployeeSaveResult(failure: error);
      changed = result.fold((_) => null, (p) => p);
    }
    if (!authorized()) {
      return const EmployeeSaveResult(failure: PermissionFailure());
    }
    final result = await writeEmployee(
      draft,
      original.partyId,
      original: original,
    );
    final error = result.fold((f) => f, (_) => null);
    if (error == null) {
      return EmployeeSaveResult(employee: result.fold((_) => null, (e) => e));
    }
    if (changed != null && authorized()) {
      final restored = await updateParty(changed, {
        'name': person.name,
        'phone': person.phone,
      });
      if (restored.isLeft()) {
        return EmployeeSaveResult(failure: error, retainedPartyId: person.id);
      }
    }
    return EmployeeSaveResult(failure: error);
  }
}
