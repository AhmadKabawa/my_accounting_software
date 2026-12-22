import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/image/image_upload_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/image_keys.dart';
import 'package:accounting_software/app/core/platform/image_picker/image_picker_port.dart';
import 'package:accounting_software/app/features/print_templates/presentation/cubit/print_asset_upload.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/storage/storage_image_uploader.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/print_templates/data/print_storage_asset_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/print_image_fixtures.dart';

class _Api extends Mock implements IApiClient {}

class _Access extends Mock implements AccessCubit {}

class _AccessState extends Mock implements AccessState {}

class _Picker implements ImagePickerPort {
  _Picker(this.read);

  final Future<PickedImage?> Function() read;

  @override
  Future<PickedImage?> pickImage() => read();
}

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

  ImageUploadCubit createUpload(Future<PickedImage?> Function() read) {
    final cubit = createPrintAssetUpload(
      picker: _Picker(read),
      repository: assets,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  ImageUploadCubit pick(
    Uint8List bytes, {
    String extension = 'png',
    String mimeType = 'image/png',
  }) => createUpload(
    () async => PickedImage(
      bytes: bytes,
      fileName: 'logo.$extension',
      mimeType: mimeType,
    ),
  );

  test(
    'picker rejects empty bytes and non-image content without uploading',
    () async {
      for (final bytes in [
        Uint8List(0),
        Uint8List.fromList([1, 2, 3]),
      ]) {
        final cubit = pick(bytes);
        await cubit.pickAndUpload();
        expect(cubit.state, const ImageUploadFailed(ImageKeys.unsupportedType));
      }
      verifyZeroInteractions(api);
    },
  );

  test('picker read failure has a separate message', () async {
    final cubit = createUpload(
      () async => throw StateError('File read failed'),
    );
    await cubit.pickAndUpload();
    expect(cubit.state, const ImageUploadFailed(ImageKeys.readFailed));
    verifyZeroInteractions(api);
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

  test('returns a dimensions error for a truncated image header', () async {
    final result = await assets.upload(
      name: 'broken.png',
      bytes: Uint8List.fromList(png.sublist(0, 20)),
    );
    expect(
      (result as ApiFailure<String>).exception,
      isA<ApiException>().having(
        (error) => error.errorCode,
        'errorCode',
        'PRINT_IMAGE_DIMENSIONS',
      ),
    );
    verifyZeroInteractions(api);
  });

  testWidgets('returns a corrupted-file error when the codec fails', (
    tester,
  ) async {
    final result = await tester.runAsync(
      () => assets.upload(
        name: 'broken.png',
        bytes: Uint8List.sublistView(png, 0, 33),
      ),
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

  final fixtures = printImageFixtures();
  for (final (fixture, extension, mimeType) in [
    ('PNG', 'png', 'image/png'),
    ('JPEG baseline', 'jpg', 'image/jpeg'),
    ('WebP lossy', 'webp', 'image/webp'),
  ]) {
    testWidgets('uploads $fixture through authenticated Storage', (
      tester,
    ) async {
      final bytes = fixtures[fixture]!;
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
          'Content-Type': mimeType,
          'x-upsert': 'false',
        });
        expect(call.namedArguments[#data], bytes);
        final decode = call.namedArguments[#fromJson] as JsonFactory<String>;
        return ApiSuccess(decode({}));
      });
      final cubit = pick(bytes, extension: extension, mimeType: mimeType);
      await tester.runAsync(cubit.pickAndUpload);
      final key = (cubit.state as ImageUploadUploaded).url;
      expect(key, startsWith('templates/'));
      expect(key, endsWith('.$extension'));
      expect(PrintImageAssetLoader.isSafeAssetPath(key), isTrue);
    });
  }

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

  testWidgets('resizes a PNG whose pixel data encodes above 2 MiB', (
    tester,
  ) async {
    const side = 900;
    final random = Random(42);
    final pixels = Uint8List(side * side * 4);
    for (var index = 0; index < pixels.length; index += 4) {
      pixels[index] = random.nextInt(256);
      pixels[index + 1] = random.nextInt(256);
      pixels[index + 2] = random.nextInt(256);
      pixels[index + 3] = 255;
    }
    final largePng = (await tester.runAsync(() async {
      final imageReady = Completer<ui.Image>();
      ui.decodeImageFromPixels(
        pixels,
        side,
        side,
        ui.PixelFormat.rgba8888,
        imageReady.complete,
      );
      final image = await imageReady.future;
      try {
        final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
        return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } finally {
        image.dispose();
      }
    }))!;
    expect(largePng.length, greaterThan(PrintTemplateLimits.maxImageBytes));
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
      final image = await PrintImageAssetLoader.decode(uploaded);
      try {
        expect(image.width, lessThan(side));
        expect(image.height, image.width);
      } finally {
        image.dispose();
      }
      final decode = call.namedArguments[#fromJson] as JsonFactory<String>;
      return ApiSuccess(decode({}));
    });
    final cubit = pick(largePng);
    await tester.runAsync(cubit.pickAndUpload);
    expect(cubit.state, isA<ImageUploadUploaded>());
  });

  testWidgets('resizes a 5000 by 5000 PNG to the print upload bound', (
    tester,
  ) async {
    final largeDimensionsPng = (await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, 5000, 5000),
        ui.Paint()..color = const ui.Color(0xff336699),
      );
      final picture = recorder.endRecording();
      try {
        final image = await picture.toImage(5000, 5000);
        try {
          final data = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          return data.buffer.asUint8List(
            data.offsetInBytes,
            data.lengthInBytes,
          );
        } finally {
          image.dispose();
        }
      } finally {
        picture.dispose();
      }
    }))!;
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
    final cubit = pick(largeDimensionsPng);
    await tester.runAsync(cubit.pickAndUpload);
    expect(cubit.state, isA<ImageUploadUploaded>());
  });
}
