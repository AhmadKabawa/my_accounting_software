import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

/// D1: the price matrix is intentionally unavailable while SalesUnits uses
/// the fixed shared table. Keep its actions visible but disabled.
class ProductPricingMatrixSection extends StatelessWidget {
  const ProductPricingMatrixSection({
    super.key,
    required this.state,
    required this.canManage,
  });

  final ProductPricingState state;
  final bool canManage;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Tooltip(
        message: ProductPricingKeys.matrixDisabled.tr(context: context),
        child: AppButton(ProductPricingKeys.priceMatrix, onPressed: null),
      ),
      Tooltip(
        message: ProductPricingKeys.matrixDisabled.tr(context: context),
        child: AppButton(ProductPricingKeys.saveMatrixPrices, onPressed: null),
      ),
    ],
  );
}
