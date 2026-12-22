import 'dart:convert';
import 'dart:typed_data';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/storage/storage_image_uploader.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/print_templates/data/print_storage_asset_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Api extends Mock implements IApiClient {}

class _Access extends Mock implements AccessCubit {}

class _AccessState extends Mock implements AccessState {}

void main() {
  final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC',
  );
  late _Api api;
  late _Access access;
  late PrintStorageAssetRepository assets;

  setUpAll(() {
    registerFallbackValue(const AppEndpoint('/unused'));
    registerFallbackValue(Options());
  });

  setUp(() {
    api = _Api();
    access = _Access();
    final state = _AccessState();
    when(() => access.state).thenReturn(state);
    when(() => state.isReady).thenReturn(true);
    when(() => access.can(Permissions.printTemplates.manage)).thenReturn(true);
    assets = PrintStorageAssetRepository(
      api,
      StorageImageUploader(api),
      access,
    );
  });

  test(
    'rejects oversized, SVG and incorrect signature before network contact',
    () async {
      final results = await Future.wait([
        assets.upload(
          name: 'logo.png',
          bytes: Uint8List(PrintTemplateLimits.maxImageBytes + 1),
        ),
        assets.upload(
          name: 'logo.svg',
          bytes: Uint8List.fromList(utf8.encode('<svg/>')),
        ),
        assets.upload(name: 'logo.png', bytes: Uint8List.fromList([1, 2, 3])),
        assets.upload(name: 'logo.webp', bytes: png),
      ]);
      for (final result in results) {
        expect(result, isA<ApiFailure<String>>());
      }
      verifyZeroInteractions(api);
    },
  );

  testWidgets(
    'uploads verified PNG through authenticated Storage and returns its relative key',
    (tester) async {
      when(
        () => api.post<String>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
          fromJson: any(named: 'fromJson'),
          requiresAuth: true,
        ),
      ).thenAnswer((call) async {
        expect(
          (call.positionalArguments.single as AppEndpoint).toStringPath(),
          contains('/storage/v1/object/print-assets/templates/'),
        );
        expect((call.namedArguments[#options] as Options).headers, {
          'Content-Type': 'image/png',
          'x-upsert': 'false',
        });
        final decode = call.namedArguments[#fromJson] as JsonFactory<String>;
        return ApiSuccess(decode({}));
      });
      final result = await tester.runAsync(
        () => assets.upload(name: 'logo.PNG', bytes: png),
      );
      final key = (result as ApiSuccess<String>).data;
      expect(key, startsWith('templates/'));
      expect(key, endsWith('.png'));
      expect(PrintImageAssetLoader.isSafeAssetPath(key), isTrue);
    },
  );

  test('denies upload and listing without the management permission', () async {
    when(() => access.can(Permissions.printTemplates.manage)).thenReturn(false);
    final upload =
        await assets.upload(name: 'logo.png', bytes: png) as ApiFailure<String>;
    expect((upload.exception as ApiException).type, ApiExceptionType.forbidden);
    expect(await assets.list(), isA<ApiFailure<List<String>>>());
    verifyZeroInteractions(api);
  });

  test('lists only safe object keys and caps results at 200', () async {
    const endpoint = AppEndpoint('/storage/v1/object/list/print-assets');
    when(
      () => api.post<List<Map<String, Object?>>>(
        endpoint,
        data: any(named: 'data'),
        fromJsonList: any(named: 'fromJsonList'),
        requiresAuth: true,
      ),
    ).thenAnswer((invocation) async {
      final request = invocation.namedArguments[#data] as Map;
      expect(request['limit'], 200);
      return ApiSuccess([
        {'id': 'invalid', 'name': '../escape.png'},
        for (var index = 0; index < 220; index++)
          {'id': '$index', 'name': 'asset-$index.png'},
      ]);
    });
    final result = await assets.list() as ApiSuccess<List<String>>;
    expect(result.data, hasLength(200));
    expect(result.data.every(PrintImageAssetLoader.isSafeAssetPath), isTrue);
  });
}
