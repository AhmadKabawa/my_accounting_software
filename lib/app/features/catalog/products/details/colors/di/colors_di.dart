import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';

void registerColorsDi() {
  final registry = sl<ProductBlockRegistry>();
  registry.register(ProductBlockSpec(
    id: '02.1',
    tab: ProductDetailsTab.colors,
    section: null,
    order: 10,
    builder: (_, _) => const ColorPaletteBlock(),
    titleKey: ProductColorsKeys.paletteTitle,
    descriptionKey: ProductColorsKeys.paletteDescription,
    anchorId: 'block-02-1',
    stage: ProductStage.configuration,
  ));
  registry.register(ProductBlockSpec(
    id: '02.2',
    tab: ProductDetailsTab.colors,
    section: null,
    order: 20,
    builder: (_, _) => const AddColorBlock(),
    titleKey: ProductColorsKeys.addColorTitle,
    descriptionKey: ProductColorsKeys.addColorDescription,
    anchorId: 'block-02-2',
    stage: ProductStage.configuration,
  ));
}
