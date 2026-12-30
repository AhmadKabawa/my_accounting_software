import 'package:flutter/foundation.dart';
import 'package:accounting_software/app/core/network/dio/sensitive_request.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/dio/api_client.dart';
import 'package:accounting_software/app/core/network/dio/dio_service.dart';
import 'package:accounting_software/app/core/platform/platform_capabilities.dart';
import 'package:accounting_software/app/core/network/dio/interceptors/language_interceptor.dart';
import 'package:accounting_software/app/core/network/network_info/network_info.dart';
import 'package:accounting_software/app/core/storage/secure/token_manager.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/memory_storage.dart';
import 'fake_adapter.dart';

class _Online implements NetworkInfo {
  @override
  Future<bool> get isConnected async => true;
}

class _Lang implements LanguageProvider {
  @override
  String get currentLocale => 'ar';
}

const _endpoint = AppEndpoint('/rest/v1/items');
const _refreshEndpoint = AppEndpoint('/auth/v1/token');

ApiClient clientFor(String body, {int status = 200}) {
  final service = DioService(
    tokenManager: TokenManager(storage: MemoryStorage()),
    networkInfoImpl: _Online(),
    languageProvider: _Lang(),
    refreshEndpoint: _refreshEndpoint,
    requestSendTimeoutCapability: const PlatformRequestSendTimeoutCapability(),
  );
  service.dio.httpClientAdapter = RoutedAdapter(
    (_) async => RoutedAdapter.json(status, body),
  );
  return ApiClient(dioService: service);
}

class _Item {
  _Item(this.id);
  final int id;
}

_Item _parse(Map<String, dynamic> json) => _Item(json['id'] as int);

void main() {
  for (final (status, code) in [
    (401, 'UNAUTHENTICATED'),
    (500, 'FLAG_UPDATE_FAILED'),
  ]) {
    test(
      'credential-bearing failure on $status is redacted and never replayed',
      () async {
        final messages = <String>[];
        final original = debugPrint;
        debugPrint = (message, {wrapWidth}) => messages.add(message ?? '');
        addTearDown(() => debugPrint = original);
        final tokens = TokenManager(storage: MemoryStorage());
        await tokens.saveAuthTokens(
          accessToken: 'test-access',
          refreshToken: 'test-refresh',
          userId: 'test',
        );
        final service = DioService(
          tokenManager: tokens,
          networkInfoImpl: _Online(),
          languageProvider: _Lang(),
          refreshEndpoint: _refreshEndpoint,
          requestSendTimeoutCapability:
              const PlatformRequestSendTimeoutCapability(),
        );
        const testSecret = 'dummy-credential-only-for-tests';
        final adapter = RoutedAdapter(
          (_) async => RoutedAdapter.json(
            status,
            '{"error":"$code","message":"$testSecret"}',
          ),
        );
        service.dio.httpClientAdapter = adapter;
        final result = await ApiClient(dioService: service)
            .post<Map<String, dynamic>>(
              _endpoint,
              options: Options(
                extra: {sensitiveRequestKey: true, 'idempotent': true},
              ),
              data: const {'temp_password': testSecret},
            );
        final error =
            (result as ApiFailure<Map<String, dynamic>>).exception
                as ApiException;
        expect(error.errorCode, code);
        expect(error.message, isNot(contains(testSecret)));
        expect(messages, isEmpty);
        expect(adapter.requests.map((request) => request.path), [
          _endpoint.toStringPath(),
        ]);
        expect(await tokens.getAccessToken(), 'test-access');
      },
    );
  }

  test('SQLSTATE 40001 is a conflict even on HTTP 500', () async {
    final result = await clientFor(
      '{"code":"40001","message":"Stale access snapshot"}',
      status: 500,
    ).post<Map<String, dynamic>>(_endpoint, data: {});
    final exception =
        (result as ApiFailure<Map<String, dynamic>>).exception as ApiException;
    expect(exception.type, ApiExceptionType.conflict);
    expect(exception.errorCode, '40001');
  });

  group('objects and arrays', () {
    test('an object is parsed with fromJson', () async {
      final result = await clientFor(
        '{"id":1}',
      ).get<_Item>(_endpoint, fromJson: _parse);

      expect((result as ApiSuccess<_Item>).data.id, 1);
    });

    test('an array is parsed with fromJsonList', () async {
      final result = await clientFor('[{"id":1},{"id":2}]').get<List<_Item>>(
        _endpoint,
        fromJsonList: (list) =>
            list.map((e) => _parse(e as Map<String, dynamic>)).toList(),
      );

      expect((result as ApiSuccess<List<_Item>>).data.map((e) => e.id), [1, 2]);
    });

    test('an array without fromJsonList is a failure, not a crash', () async {
      final result = await clientFor(
        '[{"id":1}]',
      ).get<_Item>(_endpoint, fromJson: _parse);

      expect(result, isA<ApiFailure<_Item>>());
    });

    test(
      'an object without fromJson is a failure when only a list parser is given',
      () async {
        final result = await clientFor(
          '{"id":1}',
        ).get<List<_Item>>(_endpoint, fromJsonList: (_) => []);

        expect(result, isA<ApiFailure<List<_Item>>>());
      },
    );
  });

  group('empty write responses', () {
    test('a 201 response with an empty body succeeds for Unit', () async {
      final result = await clientFor(
        '',
        status: 201,
      ).post<Unit>(_endpoint, fromJson: (_) => unit);

      expect(result, isA<ApiSuccess<Unit>>());
      expect((result as ApiSuccess<Unit>).data, unit);
    });

    test('an empty body remains a failure for non-Unit responses', () async {
      final result = await clientFor(
        '',
        status: 201,
      ).post<_Item>(_endpoint, fromJson: _parse);

      expect(result, isA<ApiFailure<_Item>>());
    });
  });

  group('no parser', () {
    test('returns the data when it has the requested type', () async {
      final result = await clientFor('[1,2]').get<List<dynamic>>(_endpoint);

      expect((result as ApiSuccess<List<dynamic>>).data, [1, 2]);
    });

    test('a mismatched type is a failure instead of a TypeError', () async {
      final result = await clientFor(
        '[1,2]',
      ).get<Map<String, dynamic>>(_endpoint);

      expect(result, isA<ApiFailure<Map<String, dynamic>>>());
    });
  });

  group('connection problems', () {
    ApiClient failingWith(DioExceptionType type) {
      final service = DioService(
        tokenManager: TokenManager(storage: MemoryStorage()),
        networkInfoImpl: _Online(),
        languageProvider: _Lang(),
        refreshEndpoint: _refreshEndpoint,

        requestSendTimeoutCapability:
            const PlatformRequestSendTimeoutCapability(),
      );
      service.dio.httpClientAdapter = RoutedAdapter(
        (o) async => throw DioException(requestOptions: o, type: type),
      );
      return ApiClient(dioService: service);
    }

    // POST on purpose: GETs are retried with real delays by RetryInterceptor.
    ApiExceptionType typeOf(ApiResult<dynamic> r) =>
        ((r as ApiFailure<dynamic>).exception as ApiException).type;

    test('a connection timeout is reported as no internet', () async {
      final result = await failingWith(
        DioExceptionType.connectionTimeout,
      ).post<_Item>(_endpoint, fromJson: _parse);

      expect(typeOf(result), ApiExceptionType.noInternet);
    });

    test('a connection error is reported as no internet', () async {
      final result = await failingWith(
        DioExceptionType.connectionError,
      ).post<_Item>(_endpoint, fromJson: _parse);

      expect(typeOf(result), ApiExceptionType.noInternet);
    });

    test('a slow response on an open connection stays a timeout', () async {
      final result = await failingWith(
        DioExceptionType.receiveTimeout,
      ).post<_Item>(_endpoint, fromJson: _parse);

      expect(typeOf(result), ApiExceptionType.timeout);
    });
  });

  test(
    'Supabase pagination uses Content-Range total for a one-row page',
    () async {
      final service = DioService(
        tokenManager: TokenManager(storage: MemoryStorage()),
        networkInfoImpl: _Online(),
        languageProvider: _Lang(),
        refreshEndpoint: _refreshEndpoint,

        requestSendTimeoutCapability:
            const PlatformRequestSendTimeoutCapability(),
      );
      final adapter = RoutedAdapter((options) async {
        expect(options.headers['Prefer'], 'count=exact');
        expect(options.headers['Range'], '0-0');
        return ResponseBody.fromString(
          '[{"id":1}]',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
            'content-range': ['0-0/250'],
          },
        );
      });
      service.dio.httpClientAdapter = adapter;

      final result = await ApiClient(
        dioService: service,
      ).getPaginated<_Item>(_endpoint, fromJson: _parse, page: 1, limit: 1);

      expect(result, isA<ApiSuccess<PaginatedResult<_Item>>>());
      final page = (result as ApiSuccess<PaginatedResult<_Item>>).data;
      expect(page.items, hasLength(1));
      expect(page.totalCount, 250);
      expect(page.totalPages, 250);
    },
  );

  group('errors never escape', () {
    test('a throwing fromJson becomes an ApiFailure', () async {
      final result = await clientFor(
        '{"id":1}',
      ).get<_Item>(_endpoint, fromJson: (_) => throw StateError('bad'));

      expect(result, isA<ApiFailure<_Item>>());
    });

    test('a failing paginated parse becomes an ApiFailure', () async {
      final result = await clientFor(
        '[1,2]',
      ).getPaginated<_Item>(_endpoint, fromJson: _parse);

      expect(result, isA<ApiFailure<dynamic>>());
    });

    test('an HTTP error status is mapped', () async {
      final result = await clientFor(
        '{"msg":"nope"}',
        status: 400,
      ).get<_Item>(_endpoint, fromJson: _parse);

      expect(result, isA<ApiFailure<_Item>>());
    });

    test(
      'a PostgREST check violation preserves SQLSTATE 23514 on HTTP 400',
      () async {
        final result = await clientFor(
          '{"code":"23514","message":"check constraint violated","details":"min_age must not exceed max_age"}',
          status: 400,
        ).post<dynamic>(_endpoint);

        final exception =
            (result as ApiFailure<dynamic>).exception as ApiException;
        expect(exception.errorCode, '23514');
        expect(exception.details, 'min_age must not exceed max_age');
      },
    );

    test(
      'a PostgREST conflict preserves its SQLSTATE code and details',
      () async {
        final result = await clientFor(
          '{"code":"23503","message":"foreign key violation","details":"Key is referenced"}',
          status: 409,
        ).post<dynamic>(_endpoint);

        final exception = (result as ApiFailure<dynamic>).exception;
        expect(exception, isA<ApiException>());
        expect((exception as ApiException).errorCode, '23503');
        expect(exception.details, 'Key is referenced');
      },
    );
  });
}
