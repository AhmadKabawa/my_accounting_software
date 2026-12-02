import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/localization/sizes_keys.dart';

void registerSizesDi() {
  sl<ProductBlockRegistry>().register(ProductBlockSpec(
    id: '02.3',
    tab: ProductDetailsTab.sizes,
    section: null,
    order: 30,
    builder: (_, _) => const SizesSelectionBlock(),
    titleKey: ProductSizesKeys.selectionTitle,
    descriptionKey: ProductSizesKeys.selectionDescription,
    anchorId: 'block-02-3',
    stage: ProductStage.configuration,
  ));
}
