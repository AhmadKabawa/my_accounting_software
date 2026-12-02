import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/widgets/product_details_placeholder.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/localization/wizard_keys.dart';

class ProductWizardPage extends StatelessWidget {
  const ProductWizardPage({super.key});

  @override
  Widget build(BuildContext context) => const ProductDetailsPlaceholder(
    titleKey: ProductWizardKeys.pageTitle,
    descriptionKey: ProductWizardKeys.pageDescription,
  );
}
