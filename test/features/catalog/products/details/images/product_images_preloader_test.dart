import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/cubit/locale_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/image/image_upload.dart';
import 'package:accounting_software/app/features/catalog/products/domain/services/product_storage_cleanup.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/domain/repositories/product_images_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/cubit/product_images_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/sections/product_images_preloader.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';

class _TestAssetLoader extends AssetLoader {
  const _TestAssetLoader();

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async => {};
}

class _ImagesRepository implements ProductImagesRepository {
  int productLoads = 0;
  int colorLoads = 0;
  bool failFirstProductLoad = false;
  Completer<Either<Failure, List<ProductImageEntry>>>? productGate;
  final colorGates = <Completer<Either<Failure, List<ProductImageEntry>>>>[];

  @override
  Future<Either<Failure, List<ProductImageEntry>>> loadProductImages(
    int productId,
  ) async {
    productLoads++;
    final gate = productGate;
    if (gate != null) return gate.future;
    if (failFirstProductLoad && productLoads == 1) {
      return Left(const UnexpectedFailure());
    }
    return Right(<ProductImageEntry>[]);
  }

  @override
  Future<Either<Failure, List<ProductImageEntry>>> loadColorImages(
    List<int> productColorIds,
  ) async {
    colorLoads++;
    final gate = Completer<Either<Failure, List<ProductImageEntry>>>();
    colorGates.add(gate);
    return gate.future;
  }

  @override
  Future<Either<Failure, String>> uploadImage({
    required ImageUpload image,
    required String storagePath,
  }) async => Right(storagePath);

  @override
  Future<Either<Failure, Set<String>>> readReferencedPaths(
    int productId,
  ) async => Right(<String>{});
}

class _Cleanup implements ProductStorageCleanup {
  @override
  Future<void> deletePaths(List<String> paths) async {}
}

Future<void> _flush() => pumpEventQueue(times: 5);

void main() {
  late _ImagesRepository repository;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  setUp(() async {
    await sl.reset();
    repository = _ImagesRepository();
    sl.registerSingleton<ProductImagesRepository>(repository);
    sl.registerSingleton<ProductStorageCleanup>(_Cleanup());
  });

  tearDown(() async {
    await sl.reset();
  });

  test(
    'preloads once, publishes step 7, and reuses the same sections',
    () async {
      final hub = ProductPreviewHub();
      final snapshots = ProductPreviewSnapshotStore(hub);
      final scope = ProductDetailsScope(
        productId: 7,
        readOnly: false,
        canManage: true,
        registry: ProductDraftRegistry(),
        previewHub: hub,
      );

      preloadProductImages(scope, snapshots);
      await _flush();

      expect(repository.productLoads, 1);
      final productSection =
          scope.ensure(
                ProductSectionKey.productImages,
                () => throw StateError(
                  'The preloader must own the section instance',
                ),
              )
              as ProductImagesSection;
      await productSection.load();
      expect(repository.productLoads, 1);

      final step = snapshots.stepStatuses.singleWhere(
        (status) => status.step == 7 && status.source == 'p9',
      );
      expect(step.isComplete, isTrue);
      expect(step.missingCount, 0);
      expect(snapshots.latest<ImagesPreviewSlice>(), isNotNull);

      scope.dispose();
      await snapshots.close();
      await hub.close();
    },
  );

  test('color changes request each normalized ID set only once', () async {
    final hub = ProductPreviewHub();
    final snapshots = ProductPreviewSnapshotStore(hub);
    final scope = ProductDetailsScope(
      productId: 7,
      readOnly: false,
      canManage: true,
      registry: ProductDraftRegistry(),
      previewHub: hub,
    );

    preloadProductImages(scope, snapshots);
    await _flush();
    final first = ColorsPreviewSlice([
      {'key': 'id:11', 'id': 11},
      {'key': 'temp:new', 'id': null},
    ]);
    hub.publish(first);
    await _flush();
    expect(repository.colorLoads, 1);
    hub.publish(first);
    await _flush();
    expect(repository.colorLoads, 1);
    repository.colorGates[0].complete(Right(<ProductImageEntry>[]));
    await _flush();

    hub.publish(first);
    await _flush();
    expect(repository.colorLoads, 1);

    hub.publish(
      ColorsPreviewSlice([
        {'key': 'id:12', 'id': 12},
      ]),
    );
    await _flush();
    expect(repository.colorLoads, 2);
    repository.colorGates[1].complete(Right(<ProductImageEntry>[]));
    await _flush();

    scope.dispose();
    await snapshots.close();
    await hub.close();
  });

  test('failed preload remains retryable from the section', () async {
    repository.failFirstProductLoad = true;
    final hub = ProductPreviewHub();
    final snapshots = ProductPreviewSnapshotStore(hub);
    final scope = ProductDetailsScope(
      productId: 7,
      readOnly: false,
      canManage: true,
      registry: ProductDraftRegistry(),
      previewHub: hub,
    );

    preloadProductImages(scope, snapshots);
    await _flush();
    final section =
        scope.section(ProductSectionKey.productImages)! as ProductImagesSection;
    expect(section.failed, isTrue);

    await section.load();
    expect(repository.productLoads, 2);
    expect(section.failed, isFalse);
    expect(section.hasLoaded, isTrue);

    scope.dispose();
    await snapshots.close();
    await hub.close();
  });

  testWidgets('opening ImagesBlock reuses the preloaded section instances', (
    tester,
  ) async {
    final gate = Completer<Either<Failure, List<ProductImageEntry>>>();
    repository.productGate = gate;
    final hub = ProductPreviewHub();
    final snapshots = ProductPreviewSnapshotStore(hub);
    final scope = ProductDetailsScope(
      productId: 7,
      readOnly: true,
      canManage: false,
      registry: ProductDraftRegistry(),
      previewHub: hub,
    );
    preloadProductImages(scope, snapshots);
    await tester.runAsync(_flush);
    expect(repository.productLoads, 1);
    final preloadedProductSection =
        scope.section(ProductSectionKey.productImages) as ProductImagesSection;
    final preloadedColorSection =
        scope.section(ProductSectionKey.colorImages)
            as ProductColorImagesSection;
    unawaited(preloadedProductSection.load());
    await tester.runAsync(_flush);
    expect(repository.productLoads, 1);

    await tester.pumpWidget(
      EasyLocalization(
        assetLoader: const _TestAssetLoader(),
        saveLocale: false,
        supportedLocales: LocaleCubit.supportedLocales,
        path: 'assets/translations',
        fallbackLocale: LocaleCubit.fallbackLocale,
        child: Builder(
          builder: (context) => MaterialApp(
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            home: RepositoryProvider<ProductPreviewSnapshotStore>.value(
              value: snapshots,
              child: Scaffold(
                body: ImagesBlock(
                  scope: scope,
                  repository: repository,
                  cleanup: _Cleanup(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // EasyLocalization loads translation assets through asynchronous bundle
    // I/O. Let that I/O finish outside the fake-async zone, then pump the
    // resulting provider update into the widget tree.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
    // The product request is intentionally held by [gate], so its loading
    // indicator keeps animating. A fixed frame is enough to assert reuse.
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(ImagesBlock), findsOneWidget);
    expect(
      scope.section(ProductSectionKey.productImages),
      same(preloadedProductSection),
    );
    expect(
      scope.section(ProductSectionKey.colorImages),
      same(preloadedColorSection),
    );
    expect(repository.productLoads, 1);

    scope.dispose();
    await tester.runAsync(() async {
      gate.complete(Right(<ProductImageEntry>[]));
      await _flush();
      await snapshots.close();
      await hub.close();
    });
  });

  test(
    'closing the scope during an active load detaches preview listeners',
    () async {
      final gate = Completer<Either<Failure, List<ProductImageEntry>>>();
      repository.productGate = gate;
      final hub = ProductPreviewHub();
      final snapshots = ProductPreviewSnapshotStore(hub);
      final scope = ProductDetailsScope(
        productId: 7,
        readOnly: false,
        canManage: true,
        registry: ProductDraftRegistry(),
        previewHub: hub,
      );

      preloadProductImages(scope, snapshots);
      await _flush();
      expect(repository.productLoads, 1);
      final beforeClose = snapshots.latest<ImagesPreviewSlice>();
      expect(beforeClose, isNotNull);
      scope.dispose();
      gate.complete(Right(<ProductImageEntry>[]));
      await _flush();

      expect(snapshots.latest<ImagesPreviewSlice>(), same(beforeClose));
      await snapshots.close();
      await hub.close();
    },
  );
}
