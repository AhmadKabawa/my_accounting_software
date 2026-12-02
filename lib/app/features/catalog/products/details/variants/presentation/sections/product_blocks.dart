import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/localization/variants_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/widgets/product_details_placeholder.dart';

class VariantsBlock extends StatelessWidget {
  const VariantsBlock({super.key});
  @override
  Widget build(BuildContext context) => const ProductDetailsPlaceholder(
    titleKey: ProductVariantsKeys.variantsTitle,
    descriptionKey: ProductVariantsKeys.variantsDescription,
  );
}
