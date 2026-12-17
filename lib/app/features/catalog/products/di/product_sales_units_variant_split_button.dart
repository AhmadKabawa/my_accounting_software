import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_shell_keys.dart';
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
    MessageViewWidgets.showMessage(
      context,
      messageKey: SalesUnitsKeys.addVariantFailed,
      type: MessageType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_canManageCatalog) return const SizedBox.shrink();
    return AppButton(
      SalesUnitsShellKeys.addVariant,
      icon: AppIcons.add,
      onPressed: variants == null ? null : () => _addVariant(context),
    );
  }
}
