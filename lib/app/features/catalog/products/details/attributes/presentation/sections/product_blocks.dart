import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/widgets/product_details_placeholder.dart';

class TypeAttributesBlock extends StatelessWidget {
  const TypeAttributesBlock({super.key});
  @override
  Widget build(BuildContext context) => const ProductDetailsPlaceholder(
    titleKey: ProductAttributesKeys.attributesTitle,
    descriptionKey: ProductAttributesKeys.attributesDescription,
  );
}
