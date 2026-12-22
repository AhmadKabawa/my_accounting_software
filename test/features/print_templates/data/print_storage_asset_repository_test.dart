import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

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

  test('returns a specific unsupported-format error for SVG', () async {
    final result = await assets.upload(
      name: 'logo.svg',
      bytes: Uint8List.fromList(utf8.encode('<svg/>')),
    );
    expect(
      (result as ApiFailure<String>).exception,
      isA<ApiException>().having(
        (error) => error.errorCode,
        'errorCode',
        'PRINT_IMAGE_UNSUPPORTED_FORMAT',
      ),
    );
    verifyZeroInteractions(api);
  });

  test('returns a corrupted-file error for invalid image bytes', () async {
    final result = await assets.upload(
      name: 'broken.png',
      bytes: Uint8List.fromList(png.sublist(0, 20)),
    );
    expect(
      (result as ApiFailure<String>).exception,
      isA<ApiException>().having(
        (error) => error.errorCode,
        'errorCode',
        'PRINT_IMAGE_CORRUPT',
      ),
    );
    verifyZeroInteractions(api);
  });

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
        () => assets.upload(name: 'شعار قالب (نسخة).jpg', bytes: png),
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

  testWidgets('resizes a 3 MiB PNG before uploading', (tester) async {
    final largePng = Uint8List.fromList([
      ...png,
      ...Uint8List(3 * 1024 * 1024),
    ]);
    when(
      () => api.post<String>(
        any(),
        data: any(named: 'data'),
        options: any(named: 'options'),
        fromJson: any(named: 'fromJson'),
        requiresAuth: true,
      ),
    ).thenAnswer((call) async {
      final uploaded = call.namedArguments[#data] as Uint8List;
      expect(
        uploaded.length,
        lessThanOrEqualTo(PrintTemplateLimits.maxImageBytes),
      );
      final decode = call.namedArguments[#fromJson] as JsonFactory<String>;
      return ApiSuccess(decode({}));
    });
    final result = await tester.runAsync(
      () => assets.upload(name: 'ملف (3MiB).jpg', bytes: largePng),
    );
    expect(result, isA<ApiSuccess<String>>());
  });

  testWidgets(
    'resizes a 5000 by 5000 PNG to the print upload bound',
    (tester) async {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, 5000, 5000),
        ui.Paint()..color = const ui.Color(0xff336699),
      );
      final picture = recorder.endRecording();
      final image = await picture.toImage(5000, 5000);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      picture.dispose();
      final largeDimensionsPng = data!.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      when(
        () => api.post<String>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
          fromJson: any(named: 'fromJson'),
          requiresAuth: true,
        ),
      ).thenAnswer((call) async {
        final uploaded = call.namedArguments[#data] as Uint8List;
        expect(
          uploaded.length,
          lessThanOrEqualTo(PrintTemplateLimits.maxImageBytes),
        );
        final decode = call.namedArguments[#fromJson] as JsonFactory<String>;
        return ApiSuccess(decode({}));
      });
      final result = await tester.runAsync(
        () => assets.upload(name: '5000x5000.png', bytes: largeDimensionsPng),
      );
      expect(result, isA<ApiSuccess<String>>());
    },
  );
}
