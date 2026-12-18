import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';

typedef ProductDetailsPreviewPreloader =
    void Function(
      ProductDetailsScope scope,
      ProductPreviewSnapshotStore snapshots,
    );

/// Composition-root registered loaders for persistent product-preview slices.
/// Keeps the shell independent from individual detail-section implementations.
class ProductDetailsPreviewPreloaders {
  ProductDetailsPreviewPreloaders._();

  static final Map<ProductSectionKey, ProductDetailsPreviewPreloader>
  _preloaders = {};

  static void register(
    ProductSectionKey key,
    ProductDetailsPreviewPreloader preloader,
  ) {
    _preloaders[key] = preloader;
  }

  static void preload(
    ProductDetailsScope scope,
    ProductPreviewSnapshotStore snapshots,
  ) {
    for (final preloader in _preloaders.values.toSet()) {
      preloader(scope, snapshots);
    }
  }
}
