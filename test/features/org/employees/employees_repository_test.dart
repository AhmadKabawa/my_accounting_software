import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/org/employees/data/employees_repository_impl.dart';
import 'package:accounting_software/app/features/org/employees/domain/employee.dart';
import 'package:accounting_software/app/features/org/employees/presentation/employee_keys.dart';

class _Api extends Mock implements IApiClient {}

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

  const request = 'd7421815-cd3e-4128-93a4-6133bfc83227';
  final draft = EmployeeDraft(
    requestId: request,
    name: ' New employee ',
    phone: ' 123 ',
    branch: 4,
    code: ' E1 ',
    job: ' Clerk ',
    hireDate: DateTime(2026, 3, 5, 23),
    active: true,
  );
  late _Api api;
  late EmployeesRepositoryImpl repo;

  setUpAll(() {
    registerFallbackValue((Map<String, dynamic> _) => 0);
    registerFallbackValue(
      (List<dynamic> _) => const Employee(id: 8, partyId: 7, active: true),
    );
  });

  setUp(() {
    api = _Api();
    repo = EmployeesRepositoryImpl(api);
  });

  Future<ApiResult<int>> post() => api.post<int>(
    EmployeesRepositoryImpl.create,
    data: any(named: 'data'),
    fromJson: any(named: 'fromJson'),
  );

  Future<ApiResult<Employee>> read() => api.get<Employee>(
    EmployeesRepositoryImpl.employees,
    queryParameters: {'select': EmployeesRepositoryImpl.fields, 'id': 'eq.8'},
    fromJsonList: any(named: 'fromJsonList'),
  );

  for (final linked in [false, true]) {
    test('atomic create and read, linked and replayed = $linked', () async {
      expect(
        EmployeesRepositoryImpl.create.path,
        '/rest/v1/rpc/create_employee_atomic',
      );
      when(post).thenAnswer((call) async {
        expect(call.namedArguments[#data], {
          'p_request': request,
          'p_branch': 4,
          'p_party_id': linked ? 7 : null,
          'p_name': linked ? null : 'New employee',
          'p_phone': linked ? null : '123',
          'p_employee_code': linked ? null : 'E1',
          'p_job_title': linked ? null : 'Clerk',
          'p_hire_date': linked ? null : '2026-03-05',
          'p_active': !linked,
        });
        final decode = call.namedArguments[#fromJson] as JsonFactory<int>;
        return ApiSuccess(
          decode({'employee_id': 8, 'party_id': 7, 'replayed': linked}),
        );
      });
      when(read).thenAnswer(
        (_) async => const ApiSuccess(Employee(id: 8, partyId: 7, active: true)),
      );
      final result = await repo.save(
        linked
            ? const EmployeeDraft(
                requestId: request,
                name: 'Existing',
                phone: '123',
                branch: 4,
                active: false,
                linkPartyId: 7,
              )
            : draft,
        authorized: () => true,
      );
      expect(result.succeeded, isTrue);
      expect(result.employee?.id, 8);
      verify(post).called(1);
      verify(read).called(1);
      verifyNoMoreInteractions(api);
    });
  }

  test('failed read after a committed create still succeeds', () async {
    when(post).thenAnswer((_) async => const ApiSuccess(8));
    when(read).thenAnswer((_) async => ApiFailure(ApiException.timeout()));
    final result = await repo.save(draft, authorized: () => true);
    expect(result.succeeded, isTrue);
    expect(result.createdId, 8);
    expect(result.employee, isNull);
    expect(result.failure, isNull);
  });

  for (final (code, detail, key) in [
    ('ERP22', 'EMPLOYEE_DUPLICATE', EmployeeKeys.duplicate),
    ('ERP22', 'EMPLOYEE_PARTY_INELIGIBLE', EmployeeKeys.partyIneligible),
    ('ERP22', 'EMPLOYEE_REQUEST_CONFLICT', EmployeeKeys.requestConflict),
    ('ERP22', 'EMPLOYEE_INVALID', EmployeeKeys.invalid),
    ('ERP16', 'EMPLOYEE_BRANCH', EmployeeKeys.denied),
    ('ERP16', null, EmployeeKeys.denied),
  ]) {
    test('$code $detail maps to the employee message', () async {
      when(post).thenAnswer(
        (_) async => ApiFailure(
          ApiException.erp(errorCode: code, details: detail),
        ),
      );
      final result = await repo.save(draft, authorized: () => true);
      expect(result.succeeded, isFalse);
      expect(result.createIssue?.key, key);
      verify(post).called(1);
      verifyNoMoreInteractions(api);
    });
  }

  test('no request without permission', () async {
    final result = await repo.save(draft, authorized: () => false);
    expect(result.failure, isA<PermissionFailure>());
    verifyZeroInteractions(api);
  });
}
