import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/org/employees/data/employees_repository.dart';
import 'package:accounting_software/app/features/org/employees/domain/employee.dart';
import 'package:accounting_software/app/features/org/employees/domain/employee_keys.dart';

class _Api extends Fake implements IApiClient {
  final requests = <Map<String, dynamic>>[];
  final created = <String, Map<String, dynamic>>{};
  bool loseReply = true;
  ApiException? error;
  @override
  Future<ApiResult<T>> post<T>(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    expect(path.toStringPath(), '/rest/v1/rpc/create_employee_atomic');
    final payload = Map<String, dynamic>.from(data as Map);
    requests.add(payload);
    if (error != null) return ApiFailure(error!);
    final id = payload['p_request'] as String;
    final replayed = created.containsKey(id);
    final row = created.putIfAbsent(
      id,
      () => {
        'employee_id': 8 + created.length,
        'party_id': payload['p_party_id'] ?? 7,
      },
    );
    if (loseReply) {
      loseReply = false;
      return ApiFailure(ApiException.timeout());
    }
    return ApiSuccess(fromJson!({...row, 'replayed': replayed}));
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
      final params = EmployeesRepository.listParameters(query, [2, 4]);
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

  const request = '9d980741-1db3-4cab-9caa-563669e32111';
  const draft = EmployeeDraft(
    name: 'New employee',
    branch: 4,
    active: true,
    requestId: request,
  );
  test(
    'atomic create replay sends identical UUID and payload after lost response',
    () async {
      final api = _Api();
      final repo = EmployeesRepository(api);
      final first = await repo.save(draft, authorized: () => true);
      expect(first.succeeded, isFalse);
      final second = await repo.save(draft, authorized: () => true);
      expect(second.succeeded, isTrue);
      expect(second.employee!.id, 8);
      expect(second.employee!.partyId, 7);
      expect(api.requests, hasLength(2));
      expect(api.requests.first, api.requests.last);
      expect(api.requests.first, {
        'p_request': request,
        'p_branch': 4,
        'p_party_id': null,
        'p_name': 'New employee',
        'p_phone': null,
        'p_employee_code': null,
        'p_job_title': null,
        'p_hire_date': null,
        'p_active': true,
      });
      expect(api.created, hasLength(1));
    },
  );
  test(
    'existing person sends only the party identity and errors use server details',
    () async {
      final api = _Api()..loseReply = false;
      final repo = EmployeesRepository(api);
      final result = await repo.save(
        const EmployeeDraft(
          name: 'Existing',
          phone: '123',
          branch: 4,
          active: true,
          linkPartyId: 22,
          requestId: request,
        ),
        authorized: () => true,
      );
      expect(result.employee!.partyId, 22);
      expect(api.requests.single['p_name'], isNull);
      expect(api.requests.single['p_phone'], isNull);
      expect(api.requests.single['p_party_id'], 22);
      api.error = ApiException.erp(
        errorCode: 'ERP22',
        details: 'EMPLOYEE_REQUEST_CONFLICT',
      );
      expect(
        (await repo.save(draft, authorized: () => true)).failure!.messageKey,
        EmployeeKeys.requestConflict,
      );
    },
  );
  test('denied scope and absent UUID do not send a request', () async {
    final api = _Api();
    final repo = EmployeesRepository(api);
    expect(
      (await repo.save(draft, authorized: () => false)).succeeded,
      isFalse,
    );
    expect(
      (await repo.save(
        const EmployeeDraft(name: 'Other', branch: 4, active: true),
        authorized: () => true,
      )).succeeded,
      isFalse,
    );
    expect(api.requests, isEmpty);
  });
}
