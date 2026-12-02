import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/localization/images_keys.dart';

void registerImagesDi() {
  sl<ProductBlockRegistry>().register(ProductBlockSpec(
    id: '04.1',
    tab: ProductDetailsTab.details,
    section: ProductDetailsSection.images,
    order: 10,
    builder: (_, _) => const ImagesBlock(),
    titleKey: ProductImagesKeys.imagesTitle,
    descriptionKey: ProductImagesKeys.imagesDescription,
    anchorId: 'block-04-1',
    stage: ProductStage.visualContent,
  ));
}
