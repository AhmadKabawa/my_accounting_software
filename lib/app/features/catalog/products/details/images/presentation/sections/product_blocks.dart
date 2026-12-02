import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/localization/images_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/widgets/product_details_placeholder.dart';

class ImagesBlock extends StatelessWidget {
  const ImagesBlock({super.key});
  @override
  Widget build(BuildContext context) => const ProductDetailsPlaceholder(
    titleKey: ProductImagesKeys.imagesTitle,
    descriptionKey: ProductImagesKeys.imagesDescription,
  );
}
