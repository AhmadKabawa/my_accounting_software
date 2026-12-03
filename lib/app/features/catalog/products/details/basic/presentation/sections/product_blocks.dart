import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/widgets/product_details_placeholder.dart';

class BasicInfoBlock extends StatelessWidget {
  const BasicInfoBlock({super.key, required this.scope});
  final ProductDetailsScope scope;
  @override
  Widget build(BuildContext context) => const ProductDetailsPlaceholder(
    titleKey: ProductBasicKeys.basicInfoTitle,
    descriptionKey: ProductBasicKeys.basicInfoDescription,
  );
}

class CatalogPlacementBlock extends StatelessWidget {
  const CatalogPlacementBlock({super.key, required this.scope});
  final ProductDetailsScope scope;
  @override
  Widget build(BuildContext context) => const ProductDetailsPlaceholder(
    titleKey: ProductBasicKeys.catalogPlacementTitle,
    descriptionKey: ProductBasicKeys.catalogPlacementDescription,
  );
}

class AdvancedSettingsBlock extends StatelessWidget {
  const AdvancedSettingsBlock({super.key, required this.scope});
  final ProductDetailsScope scope;
  @override
  Widget build(BuildContext context) => const ProductDetailsPlaceholder(
    titleKey: ProductBasicKeys.advancedSettingsTitle,
    descriptionKey: ProductBasicKeys.advancedSettingsDescription,
  );
}
