import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';

void registerBarcodesDi() {
  sl<ProductBlockRegistry>().register(ProductBlockSpec(
    id: '03.2',
    tab: ProductDetailsTab.details,
    section: ProductDetailsSection.barcodes,
    order: 20,
    builder: (_, _) => const BarcodesBlock(),
    titleKey: ProductBarcodesKeys.barcodesTitle,
    descriptionKey: ProductBarcodesKeys.barcodesDescription,
    anchorId: 'block-03-2',
    stage: ProductStage.salesUnits,
  ));
}
