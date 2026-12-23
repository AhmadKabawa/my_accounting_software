import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_work_panel_access.dart';
import 'product_context_summary_block.dart';
import '../details/print/presentation/print_tab.dart';
import '../details/pricing/presentation/cubit/product_pricing_cubit_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/domain/services/product_storage_cleanup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_preview_preloaders.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_sections.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/product_type/presentation/sections/product_type_block.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/localization/sizes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/localization/variants_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/di/barcodes_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/di/descriptive_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/presentation/localization/descriptive_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/di/attributes_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/di/images_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/domain/repositories/product_images_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/localization/images_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/sections/product_images_preloader.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_block.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_quantity_sales_units_block.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_sales_units_summary_block.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_sales_units_toolbar.dart';

/// Composition root for the product detail block inventory and section wiring.
void registerProductDetailBlocks() {
  registerAttributesDi();
  registerBarcodesDi();
  registerDescriptiveDi();
  registerImagesDi();
  final registry = sl<ProductBlockRegistry>();
  ProductDetailsPreviewPreloaders.register(
    ProductSectionKey.colors,
    preloadProductColors,
  );
  ProductDetailsPreviewPreloaders.register(
    ProductSectionKey.sizeGroups,
    preloadProductSizes,
  );
  ProductDetailsPreviewPreloaders.register(
    ProductSectionKey.productImages,
    preloadProductImages,
  );
  ProductDetailsPreviewPreloaders.register(
    ProductSectionKey.colorImages,
    preloadProductImages,
  );

  registry.register(
    ProductBlockSpec(
      id: '01.1',
      tab: ProductDetailsTab.basic,
      section: null,
      order: 10,
      builder: (_, scope) => BasicInfoBlock(scope: scope),
      titleKey: ProductBasicKeys.basicInfoTitle,
      descriptionKey: ProductBasicKeys.basicInfoDescription,
      anchorId: 'block-01-1',
      stage: ProductStage.identity,
      stageGroup: ProductStageGroup.identity,
      sectionKeys: {ProductSectionKey.header},
    ),
  );
  registry.register(
    ProductBlockSpec(
      id: '01.2',
      tab: ProductDetailsTab.classification,
      section: null,
      order: 20,
      builder: (_, scope) => CatalogPlacementBlock(scope: scope),
      titleKey: ProductBasicKeys.catalogPlacementTitle,
      descriptionKey: ProductBasicKeys.catalogPlacementDescription,
      anchorId: 'block-01-2',
      stage: ProductStage.identity,
      stageGroup: ProductStageGroup.classification,
      sectionKeys: {ProductSectionKey.categories, ProductSectionKey.genders},
    ),
  );
  registry.register(
    ProductBlockSpec(
      id: '01.6',
      tab: ProductDetailsTab.basic,
      section: null,
      order: 90,
      builder: (_, scope) => AdvancedSettingsBlock(scope: scope),
      titleKey: ProductBasicKeys.advancedSettingsTitle,
      descriptionKey: ProductBasicKeys.advancedSettingsDescription,
      anchorId: 'block-01-6',
      stage: ProductStage.identity,
      stageGroup: ProductStageGroup.identity,
      sectionKeys: {ProductSectionKey.header},
      collapsibleByDefault: true,
    ),
  );
  registry.register(
    ProductBlockSpec(
      id: '01.3',
      tab: ProductDetailsTab.details,
      section: ProductDetailsSection.descriptive,
      order: 30,
      builder: (_, scope) => ProductDescriptionBlock(scope: scope),
      titleKey: ProductDescriptiveKeys.descriptionTitle,
      descriptionKey: ProductDescriptiveKeys.descriptionContentDescription,
      anchorId: 'block-01-3',
      stage: ProductStage.identity,
      stageGroup: ProductStageGroup.description,
      sectionKeys: {ProductSectionKey.descriptive, ProductSectionKey.header},
    ),
  );
  registry.register(
    ProductBlockSpec(
      id: '01.4',
      tab: ProductDetailsTab.details,
      section: ProductDetailsSection.attributes,
      order: 55,
      builder: (_, scope) => MaterialsCompositionBlock(scope: scope),
      titleKey: ProductDescriptiveKeys.materialsTitle,
      descriptionKey: ProductDescriptiveKeys.materialsDescription,
      anchorId: 'block-01-4',
      stage: ProductStage.identity,
      stageGroup: ProductStageGroup.attributes,
      sectionKeys: {ProductSectionKey.descriptive},
    ),
  );
  registry.register(
    ProductBlockSpec(
      id: '01.9',
      tab: ProductDetailsTab.details,
      section: ProductDetailsSection.attributes,
      order: 56,
      builder: (_, scope) => FabricTypesBlock(scope: scope),
      titleKey: ProductDescriptiveKeys.fabricsTitle,
      descriptionKey: ProductDescriptiveKeys.fabricsDescription,
      anchorId: 'block-01-9',
      stage: ProductStage.identity,
      stageGroup: ProductStageGroup.attributes,
      sectionKeys: {ProductSectionKey.descriptive},
    ),
  );
  registry.register(
    ProductBlockSpec(
      id: '01.8',
      tab: ProductDetailsTab.details,
      section: ProductDetailsSection.descriptive,
      order: 45,
      builder: (_, scope) => DescriptiveClassificationBlock(scope: scope),
      titleKey: ProductDescriptiveKeys.classificationTitle,
      descriptionKey: ProductDescriptiveKeys.classificationDescription,
      anchorId: 'block-01-8',
      stage: ProductStage.identity,
      stageGroup: ProductStageGroup.description,
      sectionKeys: {ProductSectionKey.descriptive},
    ),
  );
  registry.register(
    ProductBlockSpec(
      id: '01.5',
      tab: ProductDetailsTab.details,
      section: ProductDetailsSection.attributes,
      order: 50,
      builder: (_, scope) => TypeAttributesBlock(scope: scope),
      titleKey: ProductAttributesKeys.attributesTitle,
      descriptionKey: ProductAttributesKeys.attributesDescription,
      anchorId: 'block-01-5',
      stage: ProductStage.identity,
      stageGroup: ProductStageGroup.attributes,
      sectionKeys: {ProductSectionKey.attributes},
    ),
  );
  registry.register(
    ProductBlockSpec(
      id: '01.7',
      tab: ProductDetailsTab.basic,
      section: null,
      order: 5,
      builder: (context, scope) {
        final header = BasicSections.ensure(scope).header;
        return BlocBuilder<ProductHeaderSection, ProductHeaderState>(
          bloc: header,
          builder: (context, state) => ProductTypeBlock(
            scope: scope,
            selectedId: state.productTypeId,
            selectedName: state.productTypeName,
            typeLocked: state.typeLocked,
            onChanged: (value) =>
                header.updateProductType(value.id, value.name),
          ),
        );
      },
      titleKey: ProductBasicKeys.productTypeLabel,
      descriptionKey: ProductBasicKeys.productTypeDescription,
      anchorId: 'block-01-7',
      stage: ProductStage.identity,
      stageGroup: ProductStageGroup.identity,
      sectionKeys: {ProductSectionKey.header, ProductSectionKey.attributes},
    ),
  );
  registry.register(
    ProductBlockSpec(
      id: '02.1',
      tab: ProductDetailsTab.colors,
      section: null,
      order: 10,
      builder: (context, scope) => ColorPaletteBlock(scope: scope),
      titleKey: ProductColorsKeys.paletteTitle,
      descriptionKey: ProductColorsKeys.paletteDescription,
      anchorId: 'block-02-1',
      stage: ProductStage.configuration,
      sectionKeys: {ProductSectionKey.colors},
    ),
  );
  registry.register(
    ProductBlockSpec(
      id: '02.3',
      tab: ProductDetailsTab.sizes,
      section: null,
      order: 30,
      builder: (_, scope) => SizesSelectionBlock(scope: scope),
      titleKey: ProductSizesKeys.selectionTitle,
      descriptionKey: ProductSizesKeys.selectionDescription,
      anchorId: 'block-02-3',
      stage: ProductStage.configuration,
      sectionKeys: {ProductSectionKey.sizeGroups, ProductSectionKey.sizes},
    ),
  );
  registry.register(
    ProductBlockSpec(
      id: '03.1',
      tab: ProductDetailsTab.variants,
      section: null,
      order: 10,
      builder: (_, scope) => VariantsBlock(scope: scope),
      titleKey: ProductVariantsKeys.variantsTitle,
      descriptionKey: ProductVariantsKeys.variantsDescription,
      anchorId: 'block-03-1',
      stage: ProductStage.salesUnits,
      sectionKeys: {ProductSectionKey.variants},
    ),
  );
  registry.register(
    ProductBlockSpec(
      id: '03.2',
      tab: ProductDetailsTab.details,
      section: ProductDetailsSection.barcodes,
      order: 20,
      builder: (_, scope) => BarcodesBlock(scope: scope),
      titleKey: ProductBarcodesKeys.barcodesTitle,
      descriptionKey: ProductBarcodesKeys.barcodesDescription,
      anchorId: 'block-03-2',
      stage: ProductStage.salesUnits,
      sectionKeys: {ProductSectionKey.barcodes},
    ),
  );
  registry.register(
    ProductBlockSpec(
      id: '04.1',
      tab: ProductDetailsTab.details,
      section: ProductDetailsSection.images,
      order: 10,
      builder: (_, scope) => ImagesBlock(
        scope: scope,
        repository: sl<ProductImagesRepository>(),
        cleanup: sl<ProductStorageCleanup>(),
      ),
      titleKey: ProductImagesKeys.imagesTitle,
      descriptionKey: ProductImagesKeys.imagesDescription,
      anchorId: 'block-04-1',
      stage: ProductStage.visualContent,
      sectionKeys: {
        ProductSectionKey.productImages,
        ProductSectionKey.colorImages,
      },
    ),
  );
  registry.register(
    ProductBlockSpec(
      id: '04.9',
      tab: ProductDetailsTab.pricing,
      section: null,
      order: 10,
      builder: (_, scope) => ProductPricingBlock(scope: scope),
      titleKey: ProductPricingKeys.title,
      descriptionKey: ProductPricingKeys.description,
      anchorId: 'block-04-9',
      stage: ProductStage.salesUnits,
    ),
  );
  registry.register(
    ProductBlockSpec(
      id: '05.1',
      tab: ProductDetailsTab.review,
      section: null,
      order: 10,
      builder: (_, scope) => ReviewBlock(scope: scope),
      titleKey: ProductPublishKeys.reviewTitle,
      descriptionKey: ProductPublishKeys.reviewDescription,
      anchorId: 'block-05-1',
      stage: ProductStage.review,
    ),
  );
}

Widget buildProductSalesUnitsSummaryBlock(ProductDetailsScope scope) =>
    !AppConfig.productRollups &&
        AppConfig.productWorkPanel &&
        sl.isRegistered<AccessCubit>() &&
        ProductWorkPanelAccess.enabledFor(sl<AccessCubit>().state)
    ? ProductContextSummaryBlock(scope: scope)
    : ProductSalesUnitsSummaryBlock(scope: scope);

Widget buildProductQuantitySalesUnitsBlock(ProductDetailsScope scope) =>
    ProductQuantitySalesUnitsBlock(scope: scope);

Widget buildProductSalesUnitsToolbarBlock(ProductDetailsScope scope) =>
    ProductSalesUnitsToolbar(scope: scope);

Widget buildProductPrintBlock(ProductDetailsScope scope) => PrintTab(
  key: ValueKey((scope, scope.printRequestRevision)),
  scope: scope,
  obtainPricing: () => ProductPricingCubitProvider.obtain(scope),
);
