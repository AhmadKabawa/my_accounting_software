import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/localization/preview_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/widgets/product_details_placeholder.dart';

class ProductPreviewColumn extends StatelessWidget {
  const ProductPreviewColumn({super.key});
  @override
  Widget build(BuildContext context) => const ProductDetailsPlaceholder(
    titleKey: ProductPreviewKeys.columnTitle,
    descriptionKey: ProductPreviewKeys.columnDescription,
  );
}
