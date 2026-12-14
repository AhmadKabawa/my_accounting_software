import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_cost_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class ProductPricingCostDialogButton extends StatelessWidget {
  const ProductPricingCostDialogButton({
    super.key,
    required this.state,
    required this.rows,
  });

  final ProductPricingState state;
  final List<ProductVariantPricing> rows;

  @override
  Widget build(BuildContext context) => AppButton(
    ProductPricingKeys.editCost,
    onPressed: state.saving || state.baseCurrency == null
        ? null
        : () => ProductPricingCostDialog.edit(
            context, rows.map((row) => row.variantId).toList(),
            null, state.baseCurrency!,
          ),
    variant: AppButtonVariant.secondary,
  );
}
