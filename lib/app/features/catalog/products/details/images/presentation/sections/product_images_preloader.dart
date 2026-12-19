import 'dart:async';

import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/domain/services/product_storage_cleanup.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/domain/repositories/product_images_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/cubit/product_images_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/sections/images_preview_sync.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';

/// Preloads only the lightweight product-image metadata needed by preview and
/// completion. Sections are stored in the scope and reused by ImagesBlock.
void preloadProductImages(
  ProductDetailsScope scope,
  ProductPreviewSnapshotStore snapshots,
) {
  if (scope.isDisposed) return;
  final productId = scope.productId;
  if (productId == null || scope.previewHub == null) return;

  final repository = sl<ProductImagesRepository>();
  final cleanup = sl<ProductStorageCleanup>();
  final productImages =
      scope.ensure(
            ProductSectionKey.productImages,
            () => ProductImagesSection(
              productId: productId,
              repository: repository,
              cleanup: cleanup,
            ),
          )
          as ProductImagesSection;
  final colorImages =
      scope.ensure(
            ProductSectionKey.colorImages,
            () => ProductColorImagesSection(
              productId: productId,
              repository: repository,
              cleanup: cleanup,
            ),
          )
          as ProductColorImagesSection;

  void publish() =>
      publishProductImagesPreview(scope, productImages, colorImages);
  productImages.addListener(publish);
  colorImages.addListener(publish);
  scope.registerDisposer(() {
    productImages.removeListener(publish);
    colorImages.removeListener(publish);
  });

  // Publish the initial loading state immediately; subsequent section
  // notifications publish both the first result and every edit.
  publish();
  if (!productImages.hasLoaded || productImages.failed) {
    unawaited(productImages.load());
  }

  void loadColors(ColorsPreviewSlice slice) {
    if (scope.isDisposed) return;
    final ids = productColorIdsFromPreview(slice);
    unawaited(colorImages.loadForColors(ids));
  }

  final latestColors = snapshots.latest<ColorsPreviewSlice>();
  if (latestColors != null) loadColors(latestColors);
  final subscription = snapshots.stream.listen((slice) {
    if (slice is ColorsPreviewSlice) loadColors(slice);
  });
  scope.registerSubscription(subscription);
}
