import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class ProductReviewDirtySections {
  const ProductReviewDirtySections._();

  static AppKey label(ProductSectionKey key) => switch (key) {
    ProductSectionKey.header => ProductPublishKeys.unsavedBasic,
    ProductSectionKey.categories => ProductPublishKeys.unsavedCategories,
    ProductSectionKey.genders => ProductPublishKeys.unsavedGenders,
    ProductSectionKey.sizeGroups || ProductSectionKey.sizes =>
      ProductPublishKeys.unsavedSizes,
    ProductSectionKey.colors => ProductPublishKeys.unsavedColors,
    ProductSectionKey.descriptive => ProductPublishKeys.unsavedDescriptive,
    ProductSectionKey.attributes => ProductPublishKeys.unsavedAttributes,
    ProductSectionKey.variants => ProductPublishKeys.unsavedVariants,
    ProductSectionKey.barcodes => ProductPublishKeys.unsavedBarcodes,
    ProductSectionKey.productImages || ProductSectionKey.colorImages =>
      ProductPublishKeys.unsavedImages,
  };

  static ProductDetailsLocation location(ProductSectionKey key) =>
      switch (key) {
        ProductSectionKey.header ||
        ProductSectionKey.categories ||
        ProductSectionKey.genders => const ProductDetailsLocation(
          tab: ProductDetailsTab.basic,
        ),
        ProductSectionKey.sizeGroups ||
        ProductSectionKey.sizes => const ProductDetailsLocation(
          tab: ProductDetailsTab.sizes,
        ),
        ProductSectionKey.colors => const ProductDetailsLocation(
          tab: ProductDetailsTab.colors,
        ),
        ProductSectionKey.descriptive => const ProductDetailsLocation(
          tab: ProductDetailsTab.details,
          section: ProductDetailsSection.descriptive,
        ),
        ProductSectionKey.attributes => const ProductDetailsLocation(
          tab: ProductDetailsTab.details,
          section: ProductDetailsSection.attributes,
        ),
        ProductSectionKey.variants => const ProductDetailsLocation(
          tab: ProductDetailsTab.variants,
        ),
        ProductSectionKey.barcodes => const ProductDetailsLocation(
          tab: ProductDetailsTab.details,
          section: ProductDetailsSection.barcodes,
        ),
        ProductSectionKey.productImages || ProductSectionKey.colorImages =>
          const ProductDetailsLocation(
            tab: ProductDetailsTab.details,
            section: ProductDetailsSection.images,
          ),
      };
}
