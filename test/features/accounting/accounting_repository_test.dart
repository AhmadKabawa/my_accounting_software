import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/accounting/data/accounting_remote.dart';
import 'package:accounting_software/app/features/accounting/data/accounting_repository_impl.dart';
import 'package:accounting_software/app/features/accounting/domain/accounting_models.dart';
import 'package:accounting_software/app/features/accounting/domain/accounting_failure_keys.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class RecordingApi implements IApiClient {
  Map<String, dynamic>? query;
  Object? payload;
  Options? requestOptions;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  final reads = <(AppEndpoint, int, Map<String, dynamic>?)>[];

  @override
  Future<ApiResult<PaginatedResult<T>>> getPaginated<T>(
    AppEndpoint path, {
    required JsonFactory<T> fromJson,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool requiresAuth = true,
    PaginatedParser parser = PaginatedParserPresets.supabase,
    int page = 1,
    int limit = 20,
  }) async {
    reads.add((path, page, queryParameters));
    final json = <String, dynamic>{
      'mapping_key': 'AR_CUSTOMERS',
      'branch_id': page == 1 ? null : 1,
      'gl_account_id': page,
    };
    return ApiSuccess(PaginatedResult<T>(
      items: [fromJson(json)], totalCount: 2,
      currentPage: page, totalPages: 2,
    ));
  }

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
    expect(path, AccountingRemote.mappings);
    query = queryParameters;
    payload = data;
    requestOptions = options;
    return ApiSuccess(fromJsonList!([data]));
  }
}

class FailureRemote extends AccountingRemote {
  FailureRemote(this.code) : super(RecordingApi());
  final String code;

  @override
  Future<ApiResult<GlAccount>> save(AccountDraft draft, GlAccount? original) async =>
      ApiFailure(ApiException.conflict(errorCode: code));
}

void main() {
  test('mapping queries use stable ordering and follow all pages', () async {
    final api = RecordingApi();
    final result = await AccountingRemote(api).readMappings();
    expect((result as ApiSuccess<List<AccountMapping>>).data, [
      const AccountMapping('AR_CUSTOMERS', null, 1),
      const AccountMapping('AR_CUSTOMERS', 1, 2),
    ]);
    expect(api.reads.map((request) => request.$1), [
      AccountingRemote.mappings, AccountingRemote.mappings,
    ]);
    expect(api.reads.map((request) => request.$2), [1, 2]);
    expect(api.reads.first.$3, {
      'select': AccountingRemote.mappingFields,
      'order': 'mapping_key.asc,branch_id.asc,id.asc',
    });
  });

  test('upsert sends explicit null and the full conflict target', () async {
    final api = RecordingApi();
    final repository = AccountingRepositoryImpl(AccountingRemote(api));
    const mapping = AccountMapping('AR_CUSTOMERS', null, 2);
    final result = await repository.upsert(mapping);
    expect(result.getOrElse(() => throw StateError('failed')), mapping);
    expect(api.query?['on_conflict'], 'mapping_key,branch_id');
    expect(api.payload, {'mapping_key': 'AR_CUSTOMERS', 'branch_id': null, 'gl_account_id': 2});
    expect(api.requestOptions?.headers?['Prefer'], contains('resolution=merge-duplicates'));
    expect((await repository.deleteOverride(mapping)).isLeft(), isTrue);
  });

  for (final (code, key) in [
    ('23505', AccountingFailureKeys.duplicate),
    ('ERP14', AccountingFailureKeys.invalidParent),
    ('ERP16', AccountingFailureKeys.forbidden),
  ]) {
    test('$code is translated', () async {
      final result = await AccountingRepositoryImpl(FailureRemote(code)).save(
        const AccountDraft(code: 'A', name: 'Asset', type: AccountType.asset,
          normalBalance: NormalBalance.debit, postable: false, active: true),
      );
      expect(result.fold((f) => f.messageKey, (_) => null), key);
    });
  }
}
