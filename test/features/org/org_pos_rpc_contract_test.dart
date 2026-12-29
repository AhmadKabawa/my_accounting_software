import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/org/domain/org_repository.dart';
import 'package:accounting_software/app/features/org/pos_terminals/data/org_pos_repository_impl.dart';
import 'package:accounting_software/app/features/org/pos_terminals/domain/org_pos_failure_keys.dart';
import 'package:accounting_software/app/features/org/pos_terminals/domain/org_pos_models.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _Org extends Fake implements OrgRepository {}

class _Api extends Fake implements IApiClient {
  final calls = <(String, Object?)>[];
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
    calls.add((path.toStringPath(), data));
    if (error != null) return ApiFailure(error!);
    return ApiSuccess(
      fromJson!({
        'items': [],
        'total': 31,
        'counts': {'active': 20},
      }),
    );
  }
}

void main() {
  test('POS directory sends p_desc and preserves server totals', () async {
    final api = _Api();
    final repo = OrgPosRepositoryImpl(
      api,
      (_, _, _) => throw UnimplementedError(),
      _Org(),
      () => 'request',
    );
    final page = await repo.list(
      4,
      OrgPosTab.terminals,
      const OrgPosQuery(
        page: 2,
        sort: SortCriteria.single(
          OrgPosSort.code,
          direction: SortDirection.descending,
        ),
      ),
    );
    expect(api.calls.single.$1, '/rest/v1/rpc/org_pos_terminals');
    expect(api.calls.single.$2, {
      'p_branch': 4,
      'p_search': '',
      'p_status': null,
      'p_sort': 'code',
      'p_desc': true,
      'p_limit': 25,
      'p_offset': 25,
    });
    expect(page.getOrElse(() => throw StateError('page')).rows.totalCount, 31);
  });
  test('POS errors map the details field, not message', () async {
    final api = _Api();
    final repo = OrgPosRepositoryImpl(
      api,
      (_, _, _) => throw UnimplementedError(),
      _Org(),
      () => 'request',
    );
    for (final key in OrgPosFailureKey.values) {
      api.error = ApiException.badRequest(
        errorCode: 'ERP22',
        serverMessage: 'INVALID_STATE',
        details: key.detail,
      );
      final result = await repo.setStatus(4, 2, false);
      expect(
        result.fold((f) => f, (_) => null),
        isA<ValidationFailure>().having((f) => f.messageKey, 'messageKey', key),
      );
    }
  });
}
