import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/data/datasources/product_images_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/data/repositories/product_images_repository_impl.dart';

import 'package:accounting_software/app/core/foundation/image/image_upload.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/cubit/product_images_section.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';

import 'image_test_fakes.dart';

ImageUpload _png() => ImageUpload(
  bytes: Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
  fileName: 'product.png',
  mimeType: 'image/png',
);

ProductDefinitionSaveResult _saveResult({
  Map<String, int> productImageIds = const {},
  Map<String, int> colorImageIds = const {},
}) => ProductDefinitionSaveResult(
  productId: 7,
  updatedAt: DateTime.utc(2026, 12, 8),
  colorIdMap: const {},
  variantIdMap: const {},
  barcodeIdMap: const {},
  generatedBarcodeMap: const {},
  productImageIdMap: productImageIds,
  colorImageIdMap: colorImageIds,
  appliedSections: const ['product_images', 'color_images'],
  storageCleanupPaths: const [],
);

void main() {
  group('ProductImagesSection', () {
    test(
      'uploads with the backend path, then builds B-57 metadata payload',
      () async {
        final api = ImageTestApi();
        final cleanup = ImageTestCleanup();
        final section = ProductImagesSection(
          productId: 7,
          repository: ProductImagesRepositoryImpl(
            ProductImagesRemoteDataSourceImpl(api),
          ),
          cleanup: cleanup,
          random: Random(4),
        );

        await section.load();
        final uploaded = await section.uploadImage(_png());
        final url = uploaded.fold(
          (_) => fail('upload failed'),
          (value) => value,
        );
        section.addImage(url);

        final payload = section.buildPayload();
        final rows = payload['product_images'] as List;
        final row = rows.single as Map<String, Object?>;
        expect(
          row['image_url'],
          matches(RegExp(r'^products/7/[0-9a-f-]{36}\.png$')),
        );
        expect(row['image_type'], 'other');
        expect(row['is_primary'], isTrue);
        expect(row['sort_order'], 0);
        expect(row['temp_id'], isA<String>());
        expect(
          api.requests.any(
            (request) =>
                request.method == 'POST' &&
                request.path.startsWith(
                  '/storage/v1/object/product-images/products/7/',
                ),
          ),
          isTrue,
        );
        expect(section.pendingUploads, [row['image_url']]);
        expect(section.isDirty, isTrue);
      },
    );

    test(
      'B-57 failure leaves the same pending path and dirty payload for retry',
      () async {
        final section = ProductImagesSection(
          productId: 7,
          repository: ProductImagesRepositoryImpl(
            ProductImagesRemoteDataSourceImpl(ImageTestApi()),
          ),
          cleanup: ImageTestCleanup(),
          random: Random(5),
        );
        await section.load();
        final url = (await section.uploadImage(_png())).getOrElse(() => '');
        section.addImage(url);
        final first = section.buildPayload();
        final pendingBefore = List<String>.of(section.pendingUploads);

        // The coordinator deliberately has no failure callback: not calling
        // onSaved models its documented error/conflict path.
        final retry = section.buildPayload();

        expect(section.isDirty, isTrue);
        expect(section.pendingUploads, pendingBefore);
        expect(retry['product_images'], first['product_images']);
      },
    );

    test(
      'successful B-57 maps the image ID and clears pending uploads',
      () async {
        final section = ProductImagesSection(
          productId: 7,
          repository: ProductImagesRepositoryImpl(
            ProductImagesRemoteDataSourceImpl(ImageTestApi()),
          ),
          cleanup: ImageTestCleanup(),
          random: Random(6),
        );
        await section.load();
        final url = (await section.uploadImage(_png())).getOrElse(() => '');
        section.addImage(url);
        final payload = section.buildPayload();
        final row = (payload['product_images'] as List).single as Map;
        final tempId = row['temp_id'] as String;

        section.onSaved(
          _saveResult(productImageIds: {tempId: 91}),
          submittedPayload: payload,
        );

        expect(section.visibleImages.single.id, 91);
        expect(section.pendingUploads, isEmpty);
        expect(section.isDirty, isFalse);
      },
    );

    test(
      'deleting a persisted image emits explicit delete=true only',
      () async {
        final api = ImageTestApi()
          ..rowsByPath['/rest/v1/product_images'] = [
            {
              'id': 12,
              'product_id': 7,
              'image_url':
                  'products/7/00000000-0000-4000-8000-000000000001.jpg',
              'image_type': 'front',
              'alt_text': 'Front',
              'is_primary': true,
              'sort_order': 0,
            },
          ];
        final section = ProductImagesSection(
          productId: 7,
          repository: ProductImagesRepositoryImpl(
            ProductImagesRemoteDataSourceImpl(api),
          ),
          cleanup: ImageTestCleanup(),
        );
        await section.load();

        section.removeImage(section.visibleImages.single);
        final payload = section.buildPayload();
        expect(payload['product_images'], [
          {'id': 12, 'delete': true},
        ]);
        expect(section.pendingUploads, isEmpty);
      },
    );

    test(
      'ordering and primary updates are represented in B-57 payload',
      () async {
        final api = ImageTestApi()
          ..rowsByPath['/rest/v1/product_images'] = [
            {
              'id': 1,
              'product_id': 7,
              'image_url':
                  'products/7/00000000-0000-4000-8000-000000000001.jpg',
              'image_type': 'front',
              'is_primary': true,
              'sort_order': 0,
            },
            {
              'id': 2,
              'product_id': 7,
              'image_url':
                  'products/7/00000000-0000-4000-8000-000000000002.jpg',
              'image_type': 'back',
              'is_primary': false,
              'sort_order': 1,
            },
          ];
        final section = ProductImagesSection(
          productId: 7,
          repository: ProductImagesRepositoryImpl(
            ProductImagesRemoteDataSourceImpl(api),
          ),
          cleanup: ImageTestCleanup(),
        );
        await section.load();
        final second = section.visibleImages.last;

        section.setPrimary(second);
        section.moveImage(second, -1);

        expect(section.validate(), isEmpty);
        expect(section.visibleImages.first.id, 2);
        expect(section.visibleImages.first.isPrimary, isTrue);
        final rows = section.buildPayload()['product_images'] as List;
        expect(rows, hasLength(2));
        expect(rows.first['id'], 1);
        expect(rows.first['is_primary'], isFalse);
        expect(rows.last['id'], 2);
        expect(rows.last['is_primary'], isTrue);
        expect(rows.last['sort_order'], 0);
      },
    );

    test(
      'discard protects a pending path already referenced by saved metadata',
      () async {
        final api = ImageTestApi();
        final cleanup = ImageTestCleanup();
        final section = ProductImagesSection(
          productId: 7,
          repository: ProductImagesRepositoryImpl(
            ProductImagesRemoteDataSourceImpl(api),
          ),
          cleanup: cleanup,
          random: Random(7),
        );
        await section.load();
        final url = (await section.uploadImage(_png())).getOrElse(() => '');
        section.addImage(url);
        final path = section.pendingUploads.single;
        api.rowsByPath['/rest/v1/product_images'] = [
          {'image_url': path},
        ];

        section.discard();
        await Future<void>.delayed(const Duration(milliseconds: 10));

        expect(cleanup.deletedPaths, isEmpty);
        expect(section.pendingUploads, isEmpty);
        expect(section.isDirty, isFalse);
      },
    );

    test(
      'removing an unreferenced pending image delegates deletion to cleanup',
      () async {
        final api = ImageTestApi();
        final cleanup = ImageTestCleanup();
        final section = ProductImagesSection(
          productId: 7,
          repository: ProductImagesRepositoryImpl(
            ProductImagesRemoteDataSourceImpl(api),
          ),
          cleanup: cleanup,
          random: Random(8),
        );
        await section.load();
        final url = (await section.uploadImage(_png())).getOrElse(() => '');
        section.addImage(url);
        final path = section.pendingUploads.single;

        section.removeImage(section.visibleImages.single);
        await Future<void>.delayed(const Duration(milliseconds: 10));

        expect(cleanup.deletedPaths, [path]);
        expect(section.pendingUploads, isEmpty);
        expect(section.isDirty, isFalse);
      },
    );

    test('cleanup also protects a path referenced from color_images', () async {
      final api = ImageTestApi();
      final cleanup = ImageTestCleanup();
      final section = ProductImagesSection(
        productId: 7,
        repository: ProductImagesRepositoryImpl(
          ProductImagesRemoteDataSourceImpl(api),
        ),
        cleanup: cleanup,
        random: Random(10),
      );
      await section.load();
      final url = (await section.uploadImage(_png())).getOrElse(() => '');
      section.addImage(url);
      final path = section.pendingUploads.single;
      api.rowsByPath['/rest/v1/product_colors'] = [
        {'id': 55},
      ];
      api.rowsByPath['/rest/v1/color_images'] = [
        {'image_url': path},
      ];

      section.discard();
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(cleanup.deletedPaths, isEmpty);
      expect(section.pendingUploads, isEmpty);
      expect(
        api.requests.any((request) => request.path == '/rest/v1/color_images'),
        isTrue,
      );
    });

    test(
      'partial upload failure keeps the successful upload pending',
      () async {
        final api = ImageTestApi();
        final section = ProductImagesSection(
          productId: 7,
          repository: ProductImagesRepositoryImpl(
            ProductImagesRemoteDataSourceImpl(api),
          ),
          cleanup: ImageTestCleanup(),
          random: Random(11),
        );
        await section.load();
        final firstUrl = (await section.uploadImage(
          _png(),
        )).getOrElse(() => '');
        section.addImage(firstUrl);
        final successfulPath = section.pendingUploads.single;
        api.failUploads = true;

        final second = await section.uploadImage(_png());

        expect(second.isLeft(), isTrue);
        expect(section.pendingUploads, [successfulPath]);
        expect(section.visibleImages, hasLength(1));
        expect(section.isDirty, isTrue);
        final rows = section.buildPayload()['product_images'] as List;
        expect(rows.single['image_url'], successfulPath);
      },
    );

    test('discard cleans an unreferenced pending upload', () async {
      final api = ImageTestApi();
      final cleanup = ImageTestCleanup();
      final section = ProductImagesSection(
        productId: 7,
        repository: ProductImagesRepositoryImpl(
          ProductImagesRemoteDataSourceImpl(api),
        ),
        cleanup: cleanup,
        random: Random(12),
      );
      await section.load();
      final url = (await section.uploadImage(_png())).getOrElse(() => '');
      section.addImage(url);
      final path = section.pendingUploads.single;

      section.discard();
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(cleanup.deletedPaths, [path]);
      expect(section.pendingUploads, isEmpty);
      expect(section.isDirty, isFalse);
    });

    test(
      'replacing a pending upload cleans only the replaced object',
      () async {
        final api = ImageTestApi();
        final cleanup = ImageTestCleanup();
        final section = ProductImagesSection(
          productId: 7,
          repository: ProductImagesRepositoryImpl(
            ProductImagesRemoteDataSourceImpl(api),
          ),
          cleanup: cleanup,
          random: Random(13),
        );
        await section.load();
        final firstUrl = (await section.uploadImage(
          _png(),
        )).getOrElse(() => '');
        section.addImage(firstUrl);
        final oldPath = section.pendingUploads.single;
        final oldImage = section.visibleImages.single;
        final secondUrl = (await section.uploadImage(
          _png(),
        )).getOrElse(() => '');
        final newPath = section.pendingUploads.last;

        section.replaceImage(oldImage, secondUrl);
        await Future<void>.delayed(const Duration(milliseconds: 10));

        expect(cleanup.deletedPaths, [oldPath]);
        expect(section.pendingUploads, [newPath]);
        expect(section.visibleImages.single.storagePath, newPath);
        expect(section.isDirty, isTrue);
      },
    );

    test(
      'enforces the documented 5 MB limit and allowed MIME types before upload',
      () async {
        final api = ImageTestApi();
        final section = ProductImagesSection(
          productId: 7,
          repository: ProductImagesRepositoryImpl(
            ProductImagesRemoteDataSourceImpl(api),
          ),
          cleanup: ImageTestCleanup(),
        );
        await section.load();

        final tooLarge = ImageUpload(
          bytes: Uint8List(5 * 1024 * 1024 + 1),
          fileName: 'large.png',
          mimeType: 'image/png',
        );
        final unsupported = ImageUpload(
          bytes: Uint8List.fromList([0x47, 0x49, 0x46, 0x38, 0x39, 0x61]),
          fileName: 'animation.gif',
          mimeType: 'image/gif',
        );

        expect((await section.uploadImage(tooLarge)).isLeft(), isTrue);
        expect((await section.uploadImage(unsupported)).isLeft(), isTrue);
        expect(
          api.requests.where((request) => request.method == 'POST'),
          isEmpty,
        );
        expect(section.pendingUploads, isEmpty);
      },
    );

    test('failed upload leaves no pending path or dirty metadata', () async {
      final api = ImageTestApi()..failUploads = true;
      final section = ProductImagesSection(
        productId: 7,
        repository: ProductImagesRepositoryImpl(
          ProductImagesRemoteDataSourceImpl(api),
        ),
        cleanup: ImageTestCleanup(),
      );
      await section.load();

      final result = await section.uploadImage(_png());

      expect(result.isLeft(), isTrue);
      expect(section.pendingUploads, isEmpty);
      expect(section.isDirty, isFalse);
    });
  });

  group('ProductColorImagesSection', () {
    test(
      'successful B-57 maps the color image ID and clears pending uploads',
      () async {
        final section = ProductColorImagesSection(
          productId: 7,
          repository: ProductImagesRepositoryImpl(
            ProductImagesRemoteDataSourceImpl(ImageTestApi()),
          ),
          cleanup: ImageTestCleanup(),
          random: Random(14),
        );
        final url = (await section.uploadImage(
          _png(),
          productColorId: 55,
        )).getOrElse(() => '');
        section.addImage(url, productColorId: 55);
        final payload = section.buildPayload();
        final row = (payload['color_images'] as List).single as Map;
        final tempId = row['temp_id'] as String;

        section.onSaved(
          _saveResult(colorImageIds: {tempId: 96}),
          submittedPayload: payload,
        );

        expect(section.visibleImages.single.id, 96);
        expect(section.visibleImages.single.productColorId, 55);
        expect(section.pendingUploads, isEmpty);
        expect(section.isDirty, isFalse);
      },
    );

    test(
      'temporary color cannot be uploaded; persisted color uses its ID path',
      () async {
        final api = ImageTestApi();
        final section = ProductColorImagesSection(
          productId: 7,
          repository: ProductImagesRepositoryImpl(
            ProductImagesRemoteDataSourceImpl(api),
          ),
          cleanup: ImageTestCleanup(),
          random: Random(9),
        );

        final temporary = await section.uploadImage(_png());
        expect(temporary.isLeft(), isTrue);
        expect(
          api.requests.where((request) => request.method == 'POST'),
          isEmpty,
        );

        final persisted = await section.uploadImage(_png(), productColorId: 55);
        final url = persisted.getOrElse(() => fail('upload failed'));
        section.addImage(url, productColorId: 55);
        final payload = section.buildPayload();
        final row = (payload['color_images'] as List).single as Map;
        expect(row['product_color_id'], 55);
        expect(
          row['image_url'],
          matches(RegExp(r'^colors/55/[0-9a-f-]{36}\.png$')),
        );
      },
    );
  });
}
