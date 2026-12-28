import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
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

  Future<Either<Failure, EmployeeParty>> createParty(
    EmployeeDraft draft,
  ) async => (await api.post<EmployeeParty>(
    parties,
    data: {...draft.personFields, 'party_type': 'PERSON', 'is_active': true},
    queryParameters: {'select': partyFields},
    options: _returnRow,
    fromJsonList: (rows) => _single(rows, party),
  )).toEither();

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
    Employee? original,
  }) async {
    final result = original == null
        ? await api.post<Employee>(
            employees,
            data: {...draft.workFields, 'party_id': partyId},
            queryParameters: {'select': fields},
            options: _returnRow,
            fromJsonList: (rows) => _single(rows, decode),
          )
        : await api.patch<Employee>(
            employees,
            data: draft.workFields,
            queryParameters: {
              'id': 'eq.${original.id}',
              'select': fields,
              if (original.updatedAt != null)
                'updated_at': 'eq.${original.updatedAt}',
            },
            options: _returnRow,
            fromJsonList: (rows) => _single(rows, decode),
          );
    return result.toEither();
  }

  Future<Either<Failure, List<Employee>>> byParty(int partyId) async =>
      (await api.get<List<Employee>>(
        employees,
        queryParameters: {'select': fields, 'party_id': 'eq.$partyId'},
        fromJsonList: (rows) => rows
            .map((r) => decode(Map<String, dynamic>.from(r as Map)))
            .toList(),
      )).toEither();

  Future<Either<Failure, Unit>> deleteNewParty(EmployeeParty created) async =>
      (await api.delete(
        parties,
        queryParameters: {
          'id': 'eq.${created.id}',
          if (created.updatedAt != null)
            'updated_at': 'eq.${created.updatedAt}',
        },
      )).toEither();

  /// save_party_role supports CUSTOMER/SUPPLIER only. For new employees, only a
  /// party created by this request may be compensated. An uncertain lookup or
  /// cleanup returns its identity instead of blindly reinserting another party.
  @override
  Future<EmployeeSaveResult> save(
    EmployeeDraft draft, {
    Employee? original,
    required bool Function() authorized,
  }) async {
    if (!authorized())
      return const EmployeeSaveResult(failure: PermissionFailure());
    if (original != null) return _edit(draft, original, authorized);
    EmployeeParty? created;
    var id = draft.linkPartyId;
    if (id == null) {
      final person = await createParty(draft);
      final error = person.fold((f) => f, (_) => null);
      if (error != null) return EmployeeSaveResult(failure: error);
      created = person.fold((_) => null, (p) => p)!;
      id = created.id;
    }
    if (!authorized())
      return EmployeeSaveResult(
        failure: const PermissionFailure(),
        retainedPartyId: id,
      );
    final written = await writeEmployee(draft, id);
    final employee = written.fold((_) => null, (row) => row);
    if (employee != null) return EmployeeSaveResult(employee: employee);
    final failure = written.fold((f) => f, (_) => const UnexpectedFailure());
    if (!authorized())
      return EmployeeSaveResult(
        failure: const PermissionFailure(),
        retainedPartyId: id,
      );
    final partyCreated = created;
    final check = await byParty(id);
    return check.fold(
      (_) async => EmployeeSaveResult(failure: failure, retainedPartyId: id),
      (rows) async {
        if (!authorized())
          return EmployeeSaveResult(
            failure: const PermissionFailure(),
            retainedPartyId: id,
          );
        if (rows.length == 1 &&
            (partyCreated != null || _matchesWork(rows.single, draft))) {
          return EmployeeSaveResult(employee: rows.single);
        }
        if (partyCreated == null || rows.isNotEmpty || !authorized()) {
          return EmployeeSaveResult(failure: failure, retainedPartyId: id);
        }
        final cleanup = await deleteNewParty(partyCreated);
        // DELETE can return success for zero rows after an optimistic conflict.
        // Confirm absence before allowing another create.
        final found = await api.get<List<dynamic>>(
          parties,
          queryParameters: {'select': 'id', 'id': 'eq.$id'},
          fromJsonList: (rows) => rows,
        );
        final absent = found is ApiSuccess<List<dynamic>> && found.data.isEmpty;
        return EmployeeSaveResult(
          failure: failure,
          retainedPartyId: cleanup.isRight() && absent ? null : id,
        );
      },
    );
  }

  bool _matchesWork(Employee row, EmployeeDraft draft) =>
      row.branch == draft.branch &&
      row.code == draft.code?.trim() &&
      row.job == draft.job?.trim() &&
      row.active == draft.active &&
      (row.hireDate == null && draft.hireDate == null ||
          row.hireDate != null &&
              draft.hireDate != null &&
              row.hireDate!.year == draft.hireDate!.year &&
              row.hireDate!.month == draft.hireDate!.month &&
              row.hireDate!.day == draft.hireDate!.day);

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
    final result = await writeEmployee(
      draft,
      original.partyId,
      original: original,
    );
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
