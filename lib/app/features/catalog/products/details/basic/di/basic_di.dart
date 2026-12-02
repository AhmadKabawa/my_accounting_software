import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';

void registerBasicDi() {
  final registry = sl<ProductBlockRegistry>();
  registry.register(ProductBlockSpec(
    id: '01.1',
    tab: ProductDetailsTab.basic,
    section: null,
    order: 10,
    builder: (_, _) => const BasicInfoBlock(),
    titleKey: ProductBasicKeys.basicInfoTitle,
    descriptionKey: ProductBasicKeys.basicInfoDescription,
    anchorId: 'block-01-1',
    stage: ProductStage.identity,
    stageGroup: ProductStageGroup.identity,
  ));
  registry.register(ProductBlockSpec(
    id: '01.2',
    tab: ProductDetailsTab.basic,
    section: null,
    order: 20,
    builder: (_, _) => const CatalogPlacementBlock(),
    titleKey: ProductBasicKeys.catalogPlacementTitle,
    descriptionKey: ProductBasicKeys.catalogPlacementDescription,
    anchorId: 'block-01-2',
    stage: ProductStage.identity,
    stageGroup: ProductStageGroup.identity,
  ));
  registry.register(ProductBlockSpec(
    id: '01.6',
    tab: ProductDetailsTab.details,
    section: ProductDetailsSection.attributes,
    order: 60,
    builder: (_, _) => const AdvancedSettingsBlock(),
    titleKey: ProductBasicKeys.advancedSettingsTitle,
    descriptionKey: ProductBasicKeys.advancedSettingsDescription,
    anchorId: 'block-01-6',
    stage: ProductStage.identity,
    stageGroup: ProductStageGroup.advanced,
  ));
}
