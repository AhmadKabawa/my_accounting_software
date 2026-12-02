import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';

void registerPublishDi() {
  sl<ProductBlockRegistry>().register(ProductBlockSpec(
    id: '05.1',
    tab: ProductDetailsTab.review,
    section: null,
    order: 10,
    builder: (_, _) => const ReviewBlock(),
    titleKey: ProductPublishKeys.reviewTitle,
    descriptionKey: ProductPublishKeys.reviewDescription,
    anchorId: 'block-05-1',
    stage: ProductStage.review,
  ));
}
