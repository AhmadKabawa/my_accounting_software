import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

class _ApiClient extends Mock implements IApiClient {}
class _FakeOptions extends Fake implements Options {}

void main() {
  setUpAll(() => registerFallbackValue(_FakeOptions()));

  test('fetches a safe public asset without auth and caches the bytes', () async {
    final api = _ApiClient();
    const path = 'products/vaude-logo.png';
    final bytes = Uint8List.fromList([1, 2, 3, 4]);
    when(() => api.get<Uint8List>(
      AppEndpoint('/storage/v1/object/public/print-assets/$path'),
      options: any(named: 'options'),
      requiresAuth: false,
    )).thenAnswer((invocation) async {
      final options = invocation.namedArguments[#options] as Options;
      expect(options.responseType, ResponseType.bytes);
      return ApiSuccess<Uint8List>(bytes);
    });

    final resolver = PrintStorageImageAssetResolver(api);
    final first = await resolver.resolve(path);
    final second = await resolver.resolve(path);

    expect(first, bytes);
    expect(second, bytes);
    verify(() => api.get<Uint8List>(
      AppEndpoint('/storage/v1/object/public/print-assets/$path'),
      options: any(named: 'options'),
      requiresAuth: false,
    )).called(1);
  });

  test('rejects unsafe asset paths before making a request', () async {
    final api = _ApiClient();
    final resolver = PrintStorageImageAssetResolver(api);

    expect(await resolver.resolve('../private/logo.png'), isNull);
    verifyNever(() => api.get<Uint8List>(
      any(),
      options: any(named: 'options'),
      requiresAuth: false,
    ));
  });

  test('isValid rejects bytes that are not a supported image', () async {
    final api = _ApiClient();
    const path = 'products/not-an-image.png';
    when(() => api.get<Uint8List>(
      AppEndpoint('/storage/v1/object/public/print-assets/$path'),
      options: any(named: 'options'),
      requiresAuth: false,
    )).thenAnswer((_) async => ApiSuccess<Uint8List>(
      Uint8List.fromList([1, 2, 3, 4]),
    ));

    expect(await PrintStorageImageAssetResolver(api).isValid(path), isFalse);
  });
}
