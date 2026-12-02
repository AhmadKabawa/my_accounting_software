import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/presentation/localization/descriptive_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/widgets/product_details_placeholder.dart';

class DescriptiveClassificationBlock extends StatelessWidget {
  const DescriptiveClassificationBlock({super.key});
  @override
  Widget build(BuildContext context) => const ProductDetailsPlaceholder(
    titleKey: ProductDescriptiveKeys.classificationTitle,
    descriptionKey: ProductDescriptiveKeys.classificationDescription,
  );
}

class MaterialsCompositionBlock extends StatelessWidget {
  const MaterialsCompositionBlock({super.key});
  @override
  Widget build(BuildContext context) => const ProductDetailsPlaceholder(
    titleKey: ProductDescriptiveKeys.materialsTitle,
    descriptionKey: ProductDescriptiveKeys.materialsDescription,
  );
}
