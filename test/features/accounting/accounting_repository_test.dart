import 'package:dartz/dartz.dart';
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
  bool duplicateMapping = false;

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
    if (duplicateMapping) {
      return ApiFailure(ApiException.conflict(errorCode: '23505'));
    }
    return ApiSuccess(fromJsonList!([data]));
  }
}

class FailureRemote extends AccountingRemote {
  FailureRemote(this.code) : super(RecordingApi());
  final String code;

  @override
  Future<ApiResult<GlAccount?>> save(AccountDraft draft, GlAccount? original) async =>
      ApiFailure(ApiException.conflict(errorCode: code));
}

class _AccountApi extends RecordingApi {
  static const initialVersion = '2026-12-28T15:00:00.123456+00:00';
  static const editedVersion = '2026-12-28T15:00:01.123456+00:00';
  final row = <String, dynamic>{
    'id': 7,
    'code': 'A',
    'name': 'Original',
    'account_type': 'ASSET',
    'normal_balance': 'DEBIT',
    'is_postable': false,
    'is_system': false,
    'is_active': true,
    'updated_at': initialVersion,
  };
  int writes = 0;

  @override
  Future<ApiResult<T>> patch<T>(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool? requiresAuth,
  }) async {
    expect(path, AccountingRemote.accounts);
    expect(queryParameters?['id'], 'eq.7');
    expect(options?.headers?['Prefer'], 'return=representation');
    writes++;
    if (queryParameters?['updated_at'] != 'eq.${row['updated_at']}') {
      return ApiSuccess(fromJsonList!([]));
    }
    row.addAll(data as Map<String, dynamic>);
    row['updated_at'] = editedVersion;
    return ApiSuccess(fromJsonList!([row]));
  }
}

class _MappingApi extends RecordingApi {
  final row = <String, dynamic>{
    'mapping_key': 'AR_CUSTOMERS',
    'branch_id': 3,
    'gl_account_id': 5,
    'updated_at': _AccountApi.initialVersion,
  };

  bool _matches(Map<String, dynamic>? query) {
    expect(query?['mapping_key'], 'eq."AR_CUSTOMERS"');
    expect(query?['branch_id'], 'eq.3');
    return query?['updated_at'] == 'eq.${row['updated_at']}';
  }

  @override
  Future<ApiResult<T>> patch<T>(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool? requiresAuth,
  }) async {
    expect(path, AccountingRemote.mappings);
    if (!_matches(queryParameters)) return ApiSuccess(fromJsonList!([]));
    row.addAll(data as Map<String, dynamic>);
    row['updated_at'] = _AccountApi.editedVersion;
    return ApiSuccess(fromJsonList!([row]));
  }

  @override
  Future<ApiResult<Unit>> delete(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool? requiresAuth,
  }) async {
    expect(path, AccountingRemote.mappings);
    if (_matches(queryParameters)) row.clear();
    return const ApiSuccess(unit);
  }

  @override
  Future<ApiResult<T>> get<T>(
    AppEndpoint path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool? requiresAuth,
  }) async {
    expect(path, AccountingRemote.mappings);
    expect(queryParameters?['mapping_key'], 'eq."AR_CUSTOMERS"');
    expect(queryParameters?['branch_id'], 'eq.3');
    expect(queryParameters?['limit'], '1');
    return ApiSuccess(fromJsonList!([if (row.isNotEmpty) row]));
  }
}

void main() {
  test('a second editor cannot overwrite the first account update', () async {
    final api = _AccountApi();
    final remote = AccountingRemote(api);
    final repository = AccountingRepositoryImpl(remote);
    final original = remote.decodeAccount(api.row);
    AccountDraft draft(String name) => AccountDraft(
      code: 'A', name: name, type: AccountType.asset,
      normalBalance: NormalBalance.debit, postable: false, active: true,
    );

    final first = await repository.save(draft('First editor'), original: original);
    expect(first.getOrElse(() => throw StateError('failed')).updatedAt,
        _AccountApi.editedVersion);
    final second = await repository.save(draft('Stale editor'), original: original);
    expect(second.fold((failure) => failure.messageKey, (_) => null),
        AccountingFailureKeys.accountChanged);
    expect(api.row['name'], 'First editor');

    final unversioned = remote.decodeAccount({...api.row, 'updated_at': null});
    final missing = await repository.save(draft('Unversioned'), original: unversioned);
    expect(missing.fold((failure) => failure.messageKey, (_) => null),
        AccountingFailureKeys.accountChanged);
    expect(api.writes, 2);
  });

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

  test('global mapping creation sends explicit null and reports a collision', () async {
    final api = RecordingApi();
    final repository = AccountingRepositoryImpl(AccountingRemote(api));
    const mapping = AccountMapping('AR_CUSTOMERS', null, 2);
    final result = await repository.upsert(mapping);
    expect(result.getOrElse(() => throw StateError('failed')), mapping);
    expect(api.query?.containsKey('on_conflict'), isFalse);
    expect(api.payload, {'mapping_key': 'AR_CUSTOMERS', 'branch_id': null, 'gl_account_id': 2});
    expect(api.requestOptions?.headers?['Prefer'], 'return=representation');
    api.duplicateMapping = true;
    final duplicate = await repository.upsert(mapping);
    expect(duplicate.fold((f) => f.messageKey, (_) => null),
        AccountingFailureKeys.mappingChanged);
    expect((await repository.deleteOverride(mapping)).isLeft(), isTrue);
  });

  test('a stale mapping can neither update nor remove the current override', () async {
    final api = _MappingApi();
    final remote = AccountingRemote(api);
    final repository = AccountingRepositoryImpl(remote);
    final original = remote.decodeMapping(api.row);
    final saved = await repository.upsert(const AccountMapping('AR_CUSTOMERS', 3, 6), original: original);
    final current = saved.getOrElse(() => throw StateError('failed'));

    final stale = await repository.upsert(const AccountMapping('AR_CUSTOMERS', 3, 7), original: original);
    expect(stale.fold((f) => f.messageKey, (_) => null), AccountingFailureKeys.mappingChanged);
    final rejectedDelete = await repository.deleteOverride(original);
    expect(rejectedDelete.fold((f) => f.messageKey, (_) => null), AccountingFailureKeys.mappingChanged);
    expect(api.row['gl_account_id'], 6);
    expect((await repository.deleteOverride(current)).isRight(), isTrue);
    expect(api.row, isEmpty);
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
