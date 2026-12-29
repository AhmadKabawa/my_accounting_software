import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/org/employees/data/employees_repository_impl.dart';
import 'package:accounting_software/app/features/org/employees/domain/employee.dart';

class _Api extends Mock implements IApiClient {}

class _Repo extends EmployeesRepositoryImpl {
  _Repo() : super(_Api());
  int creates = 0, deletes = 0, writes = 0;
  bool uncertain = false, failWrite = true;
  List<Employee> existing = const [];
  @override
  Future<Either<Failure, EmployeeParty>> createParty(
    EmployeeDraft draft,
  ) async {
    creates++;
    return const Right(
      EmployeeParty(
        id: 7,
        name: 'New employee',
        updatedAt: '2026-12-25T00:00:00Z',
      ),
    );
  }

  @override
  Future<Either<Failure, Employee>> writeEmployee(
    EmployeeDraft draft,
    int partyId, {
    Employee? original,
  }) async {
    writes++;
    expect(partyId, 7);
    return failWrite
        ? const Left(ServerFailure())
        : const Right(Employee(id: 8, partyId: 7, active: true));
  }

  @override
  Future<Either<Failure, List<Employee>>> byParty(int partyId) async =>
      uncertain ? const Left(NetworkFailure()) : Right(existing);
  @override
  Future<Either<Failure, Unit>> deleteNewParty(EmployeeParty created) async {
    deletes++;
    return const Right(unit);
  }
}

void main() {
  test(
    'employee search keeps branch scope and sorts by the visible party name',
    () {
      final query = const EmployeeQuery(
        page: 3,
        active: true,
        sort: EmployeeSort.name,
        ascending: false,
      ).withSearch('Staff');
      final params = EmployeesRepositoryImpl.listParameters(query, [2, 4]);
      expect(query.page, 1);
      expect(params['order'], 'party(name).desc.nullslast,id.asc');
      expect(params['party_search.name'], 'ilike."*Staff*"');
      expect(
        params['and'],
        contains('or(branch_id.in.(2,4),branch_id.is.null)'),
      );
      expect(params['and'], contains('employee_code.ilike."*Staff*"'));
      expect(params['is_active'], 'eq.true');
    },
  );

  const draft = EmployeeDraft(name: 'New employee', branch: 4, active: true);
  test(
    'compensates a known failed employee insert, only for newly created party',
    () async {
      final repo = _Repo();
      when(
        () => repo.api.get<List<dynamic>>(
          EmployeesRepositoryImpl.parties,
          queryParameters: {'select': 'id', 'id': 'eq.7'},
          fromJsonList: any(named: 'fromJsonList'),
        ),
      ).thenAnswer((_) async => const ApiSuccess([]));
      final result = await repo.save(draft, authorized: () => true);
      expect(result.succeeded, isFalse);
      expect(result.retainedPartyId, isNull);
      expect(repo.deletes, 1);
    },
  );
  test('uncertain partial failure retains party identity for retry', () async {
    final repo = _Repo()..uncertain = true;
    final result = await repo.save(draft, authorized: () => true);
    expect(result.retainedPartyId, 7);
    expect(repo.deletes, 0);
    repo.failWrite = false;
    final retry = await repo.save(
      const EmployeeDraft(
        name: 'New employee',
        branch: 4,
        active: true,
        linkPartyId: 7,
      ),
      authorized: () => true,
    );
    expect(retry.succeeded, isTrue);
    expect(repo.creates, 1);
  });
  test(
    'a completed retained-party write is reconciled instead of reinserting',
    () async {
      final repo = _Repo()
        ..existing = const [
          Employee(id: 8, partyId: 7, active: true, branch: 4),
        ];
      final result = await repo.save(
        const EmployeeDraft(
          name: 'New employee',
          branch: 4,
          active: true,
          linkPartyId: 7,
        ),
        authorized: () => true,
      );
      expect(result.succeeded, isTrue);
      expect(repo.deletes, 0);
      expect(repo.creates, 0);
    },
  );
  test('existing linked party is never compensated', () async {
    final repo = _Repo();
    final result = await repo.save(
      const EmployeeDraft(
        name: 'Existing employee',
        branch: 4,
        active: true,
        linkPartyId: 7,
      ),
      authorized: () => true,
    );
    expect(result.succeeded, isFalse);
    expect(repo.creates, 0);
    expect(repo.deletes, 0);
  });
}
