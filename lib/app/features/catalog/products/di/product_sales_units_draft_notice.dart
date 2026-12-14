import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';

class ProductSalesUnitsDraftNotice extends StatelessWidget {
  const ProductSalesUnitsDraftNotice({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) {
    final controller = scope.salesUnitsViewController;
    if (controller == null) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final tab = controller.state.activeTab;
        final count = scope.unsavedVariantCount;
        if (count == 0 ||
            tab == SalesUnitsTab.summary ||
            tab == SalesUnitsTab.variants) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InlineBanner(
              messageKey: SalesUnitsKeys.pendingVariantsAfterSave,
              messageArgs: {'count': count.toString()},
              variant: InlineBannerVariant.info,
            ),
            SizedBox(height: context.ui.spacing.sm),
          ],
        );
      },
    );
  }
}
