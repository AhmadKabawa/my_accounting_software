import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/localization/variants_keys.dart';

void registerVariantsDi() {
  sl<ProductBlockRegistry>().register(ProductBlockSpec(
    id: '03.1',
    tab: ProductDetailsTab.variants,
    section: null,
    order: 10,
    builder: (_, _) => const VariantsBlock(),
    titleKey: ProductVariantsKeys.variantsTitle,
    descriptionKey: ProductVariantsKeys.variantsDescription,
    anchorId: 'block-03-1',
    stage: ProductStage.salesUnits,
  ));
}
