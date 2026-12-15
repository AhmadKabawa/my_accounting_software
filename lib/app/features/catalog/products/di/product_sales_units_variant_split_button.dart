import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/product_details_sales_tabs_mapper.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_cubit.dart';

class ProductSalesUnitsVariantSplitButton extends StatelessWidget {
  const ProductSalesUnitsVariantSplitButton({
    super.key,
    required this.scope,
    required this.variants,
  });

  final ProductDetailsScope scope;
  final VariantsSectionCubit? variants;

  bool get _canManageCatalog => scope.canManage && !scope.readOnly;

  void _openTab(SalesUnitsTab tab) {
    scope.navigateTo(ProductDetailsSalesTabsMapper.locationForTab(tab));
  }

  void _addVariant(BuildContext context) {
    if (!_canManageCatalog) return;
    final added = variants?.addSelectedVariant() ?? false;
    if (added) {
      _openTab(SalesUnitsTab.variants);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: AppText(SalesUnitsKeys.addVariantFailed)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_canManageCatalog) return const SizedBox.shrink();
    return AppButton(
      SalesUnitsKeys.addNewVariant,
      icon: AppIcons.add,
      onPressed: variants == null ? null : () => _addVariant(context),
    );
  }
}
