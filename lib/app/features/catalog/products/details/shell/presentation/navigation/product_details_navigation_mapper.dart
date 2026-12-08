import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class ProductDetailsNavigationMapper {
  const ProductDetailsNavigationMapper._();

  static void navigate(BuildContext context, ProductDetailsLocation location) {
    final uri = GoRouterState.of(context).uri;
    context.replace(
      uri.replace(queryParameters: location.toQuery()).toString(),
    );
  }

  static ProductDetailsLocation location(BuildContext context) {
    final uri = GoRouterState.of(context).uri;
    final location = ProductDetailsLocation.fromUri(uri);
    final rawTab = uri.queryParameters['tab'];
    final rawSection = uri.queryParameters['section'];
    final invalidTab =
        rawTab != null &&
        !ProductDetailsTab.values.any((value) => value.name == rawTab);
    final invalidSection =
        rawSection != null &&
        !ProductDetailsSection.values.any((value) => value.name == rawSection);
    if (invalidTab || invalidSection) return const ProductDetailsLocation();
    return location;
  }

  static ProductStage stageFor(ProductDetailsLocation location) {
    if (location.tab == ProductDetailsTab.details) {
      return switch (location.section) {
        ProductDetailsSection.barcodes => ProductStage.salesUnits,
        ProductDetailsSection.images => ProductStage.visualContent,
        _ => ProductStage.identity,
      };
    }
    return switch (location.tab) {
      ProductDetailsTab.basic => ProductStage.identity,
      ProductDetailsTab.colors ||
      ProductDetailsTab.sizes => ProductStage.configuration,
      ProductDetailsTab.variants => ProductStage.salesUnits,
      ProductDetailsTab.details => ProductStage.identity,
      ProductDetailsTab.review => ProductStage.review,
    };
  }

  static ProductDetailsLocation locationForStage(ProductStage stage) =>
      switch (stage) {
        ProductStage.identity => const ProductDetailsLocation(
          tab: ProductDetailsTab.basic,
        ),
        ProductStage.configuration => const ProductDetailsLocation(
          tab: ProductDetailsTab.colors,
        ),
        ProductStage.salesUnits => const ProductDetailsLocation(
          tab: ProductDetailsTab.variants,
        ),
        ProductStage.visualContent => const ProductDetailsLocation(
          tab: ProductDetailsTab.details,
          section: ProductDetailsSection.images,
        ),
        ProductStage.review => const ProductDetailsLocation(
          tab: ProductDetailsTab.review,
        ),
      };

  static ProductStageGroup? groupFor(ProductDetailsLocation location) {
    // Anchor identity is more precise than the containing section: the
    // descriptive and attributes sections each contain both primary and
    // advanced blocks.
    switch (location.anchor) {
      case 'block-01-1':
        return ProductStageGroup.identity;
      case 'block-01-2':
        return ProductStageGroup.classification;
      case 'block-01-3':
        return ProductStageGroup.description;
      case 'block-01-4':
      case 'block-01-6':
        return ProductStageGroup.advanced;
      case 'block-01-5':
        return ProductStageGroup.attributes;
      case 'block-01-7':
        return ProductStageGroup.productType;
    }
    if (location.tab == ProductDetailsTab.basic) {
      return ProductStageGroup.identity;
    }
    return switch (location.section) {
      ProductDetailsSection.descriptive => ProductStageGroup.description,
      ProductDetailsSection.attributes => ProductStageGroup.attributes,
      _ => null,
    };
  }

  static Set<ProductStage> dirtyStages(ProductDraftRegistry registry) {
    final stages = <ProductStage>{};
    for (final key in registry.dirtyKeys) {
      stages.add(switch (key) {
        ProductSectionKey.header ||
        ProductSectionKey.categories ||
        ProductSectionKey.genders ||
        ProductSectionKey.sizeGroups ||
        ProductSectionKey.descriptive ||
        ProductSectionKey.attributes => ProductStage.identity,
        ProductSectionKey.colors ||
        ProductSectionKey.sizes => ProductStage.configuration,
        ProductSectionKey.variants ||
        ProductSectionKey.barcodes => ProductStage.salesUnits,
        ProductSectionKey.productImages ||
        ProductSectionKey.colorImages => ProductStage.visualContent,
      });
    }
    return stages;
  }

  static ProductDetailsLocation locationForIssue(ProductSectionKey key) =>
      switch (key) {
        ProductSectionKey.header => const ProductDetailsLocation(),
        ProductSectionKey.categories || ProductSectionKey.genders =>
          const ProductDetailsLocation(anchor: 'block-01-2'),
        ProductSectionKey.sizeGroups || ProductSectionKey.sizes =>
          const ProductDetailsLocation(tab: ProductDetailsTab.sizes),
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
        ProductSectionKey.productImages ||
        ProductSectionKey.colorImages => const ProductDetailsLocation(
          tab: ProductDetailsTab.details,
          section: ProductDetailsSection.images,
        ),
      };
}
