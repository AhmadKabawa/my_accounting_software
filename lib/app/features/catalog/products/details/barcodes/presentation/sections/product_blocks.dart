import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/widgets/product_details_placeholder.dart';

class BarcodesBlock extends StatelessWidget {
  const BarcodesBlock({super.key});
  @override
  Widget build(BuildContext context) => const ProductDetailsPlaceholder(
    titleKey: ProductBarcodesKeys.barcodesTitle,
    descriptionKey: ProductBarcodesKeys.barcodesDescription,
  );
}
