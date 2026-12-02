import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/localization/attributes_keys.dart';

void registerAttributesDi() {
  sl<ProductBlockRegistry>().register(ProductBlockSpec(
    id: '01.5',
    tab: ProductDetailsTab.details,
    section: ProductDetailsSection.attributes,
    order: 50,
    builder: (_, _) => const TypeAttributesBlock(),
    titleKey: ProductAttributesKeys.attributesTitle,
    descriptionKey: ProductAttributesKeys.attributesDescription,
    anchorId: 'block-01-5',
    stage: ProductStage.identity,
    stageGroup: ProductStageGroup.advanced,
  ));
}
