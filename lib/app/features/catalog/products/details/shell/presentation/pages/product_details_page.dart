import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/widgets/product_details_placeholder.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';

class ProductDetailsPage extends StatelessWidget {
  const ProductDetailsPage({super.key, required this.productId});

  final int productId;

  @override
  Widget build(BuildContext context) => const ProductDetailsPlaceholder(
    titleKey: ProductDetailsShellKeys.pageTitle,
    descriptionKey: ProductDetailsShellKeys.pageDescription,
  );
}
