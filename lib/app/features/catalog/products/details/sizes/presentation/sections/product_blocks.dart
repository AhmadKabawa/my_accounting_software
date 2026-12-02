import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/localization/sizes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/widgets/product_details_placeholder.dart';

class SizesSelectionBlock extends StatelessWidget {
  const SizesSelectionBlock({super.key});
  @override
  Widget build(BuildContext context) => const ProductDetailsPlaceholder(
    titleKey: ProductSizesKeys.selectionTitle,
    descriptionKey: ProductSizesKeys.selectionDescription,
  );
}
