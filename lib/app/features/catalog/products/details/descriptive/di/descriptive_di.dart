import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/presentation/localization/descriptive_keys.dart';

void registerDescriptiveDi() {
  final registry = sl<ProductBlockRegistry>();
  registry.register(ProductBlockSpec(
    id: '01.3',
    tab: ProductDetailsTab.details,
    section: ProductDetailsSection.descriptive,
    order: 30,
    builder: (_, _) => const DescriptiveClassificationBlock(),
    titleKey: ProductDescriptiveKeys.classificationTitle,
    descriptionKey: ProductDescriptiveKeys.classificationDescription,
    anchorId: 'block-01-3',
    stage: ProductStage.identity,
    stageGroup: ProductStageGroup.classification,
  ));
  registry.register(ProductBlockSpec(
    id: '01.4',
    tab: ProductDetailsTab.details,
    section: ProductDetailsSection.descriptive,
    order: 40,
    builder: (_, _) => const MaterialsCompositionBlock(),
    titleKey: ProductDescriptiveKeys.materialsTitle,
    descriptionKey: ProductDescriptiveKeys.materialsDescription,
    anchorId: 'block-01-4',
    stage: ProductStage.identity,
    stageGroup: ProductStageGroup.classification,
  ));
}
