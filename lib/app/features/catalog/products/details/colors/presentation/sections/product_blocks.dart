import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/widgets/product_details_placeholder.dart';

class ColorPaletteBlock extends StatelessWidget {
  const ColorPaletteBlock({super.key});
  @override
  Widget build(BuildContext context) => const ProductDetailsPlaceholder(
    titleKey: ProductColorsKeys.paletteTitle,
    descriptionKey: ProductColorsKeys.paletteDescription,
  );
}

class AddColorBlock extends StatelessWidget {
  const AddColorBlock({super.key});
  @override
  Widget build(BuildContext context) => const ProductDetailsPlaceholder(
    titleKey: ProductColorsKeys.addColorTitle,
    descriptionKey: ProductColorsKeys.addColorDescription,
  );
}
