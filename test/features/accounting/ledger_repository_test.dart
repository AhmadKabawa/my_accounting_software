import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/accounting/data/accounting_remote.dart';
import 'package:accounting_software/app/features/accounting/data/ledger_remote.dart';
import 'package:accounting_software/app/features/accounting/data/ledger_repository_impl.dart';
import 'package:accounting_software/app/features/accounting/domain/ledger_failure_keys.dart';
import 'package:accounting_software/app/features/accounting/domain/ledger_models.dart';
import 'package:accounting_software/app/features/accounting/domain/ledger_query.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'ledger_domain_test.dart' show period;

class LedgerApi implements IApiClient {
  Map<String, dynamic>? parameters;
  Object? payload;
  Options? opts;
  AppEndpoint? endpoint;
  int? limitUsed;
  String? errorCode;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<ApiResult<PaginatedResult<T>>> getPaginated<T>(AppEndpoint path, {
    required JsonFactory<T> fromJson, Map<String, dynamic>? queryParameters,
    Options? options, CancelToken? cancelToken, bool requiresAuth = true,
    PaginatedParser parser = PaginatedParserPresets.supabase, int page = 1, int limit = 20,
  }) async {
    endpoint = path;
    parameters = queryParameters;
    limitUsed = limit;
    expect(parser, PaginatedParserPresets.supabase);
    return ApiSuccess(PaginatedResult<T>(items: const [], totalCount: 42, currentPage: page, totalPages: 42));
  }

  @override
  Future<ApiResult<T>> patch<T>(AppEndpoint path, {
    dynamic data, Map<String, dynamic>? queryParameters, Options? options,
    JsonFactory<T>? fromJson, JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken, bool requiresAuth = true,
  }) async {
    endpoint = path; parameters = queryParameters; opts = options; payload = data;
    return ApiSuccess(fromJsonList!([]));
  }

  @override
  Future<ApiResult<T>> post<T>(AppEndpoint path, {
    dynamic data, Map<String, dynamic>? queryParameters, Options? options,
    JsonFactory<T>? fromJson, JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken, bool requiresAuth = true,
  }) async {
    endpoint = path; payload = data;
    if (errorCode != null) return ApiFailure(ApiException.conflict(errorCode: errorCode!));
    return ApiSuccess(fromJson!({'periods_created': 12}));
  }
}

void main() {
  late LedgerApi api;
  late LedgerRepositoryImpl repository;
  setUp(() {
    api = LedgerApi();
    repository = LedgerRepositoryImpl(LedgerRemote(api), AccountingRemote(api));
  });
  test('exact count request uses server pagination and query filter', () async {
    final result = await repository.journals(const LedgerQuery(status: 'DRAFT', pageSize: 1));
    expect(result.fold((_) => null, (page) => page.totalCount), 42);
    expect(api.endpoint, LedgerRemote.entries);
    expect(api.limitUsed, 1);
    expect(api.parameters?['status'], 'eq.DRAFT');
  });
  test('transition enforces current status and empty representation is conflict', () async {
    final result = await repository.transition(period(), PeriodStatus.closed);
    expect(api.endpoint, LedgerRemote.periods);
    expect(api.parameters?['id'], 'eq.3');
    expect(api.parameters?['status'], 'eq.OPEN');
    expect(api.payload, {'status': 'CLOSED'});
    expect(api.opts?.headers?['Prefer'], 'return=representation');
    expect(result.fold((f) => f.messageKey, (_) => null), LedgerFailureKeys.conflict);
  });
  test('generate year decodes periods_created and reversal sends trimmed reason', () async {
    final result = await repository.generateYear(2026);
    expect(result.getOrElse(() => -1), 12);
    expect(api.payload, {'p_year': 2026});
    expect((await repository.reverse(7, ' correction ')).isRight(), isTrue);
    expect(api.endpoint, LedgerRemote.reverseRpc);
    expect(api.payload, {'p_journal_id': 7, 'p_reason': 'correction'});
  });
  for (final (code, key) in [
    ('ERP08', LedgerFailureKeys.closedPeriod),
    ('ERP13', LedgerFailureKeys.invalidState),
    ('ERP16', LedgerFailureKeys.forbidden),
  ]) {
    test('$code is translated', () async {
      api.errorCode = code;
      final result = await repository.reverse(7, 'reason');
      expect(result.fold((failure) => failure.messageKey, (_) => null), key);
    });
  }
}
