import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_split_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/localization/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/state/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/state/sales_units_view_controller.dart';

/// Standalone price tab composition. Pricing data, mutations, and dialogs stay
/// owned by the injected content; this widget owns only tab-level actions.
class ProductPricingSalesUnitsTab extends StatelessWidget {
  const ProductPricingSalesUnitsTab({
    super.key,
    required this.controller,
    required this.contentBuilder,
    required this.primaryAction,
    required this.completeCount,
    required this.canViewPricing,
    required this.canManagePricing,
    required this.canViewCosts,
    required this.onCompletePrices,
    required this.menuEntries,
    required this.menuTooltipKey,
    required this.pendingNewVariantCount,
  });

  final SalesUnitsViewController controller;
  final Widget Function(
    SalesUnitsViewState state,
    bool canManagePricing,
    bool canViewCosts,
  ) contentBuilder;
  final AppKey primaryAction;
  final int completeCount;
  final bool canViewPricing;
  final bool canManagePricing;
  final bool canViewCosts;
  final VoidCallback onCompletePrices;
  /// Supply only actions allowed by their individual pricing/cost permissions.
  final List<AppMenuEntry> menuEntries;
  final AppKey menuTooltipKey;
  final int pendingNewVariantCount;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      if (!canViewPricing) {
        return const InlineBanner(
          messageKey: ProductPricingKeys.noPermission,
          variant: InlineBannerVariant.warning,
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (canManagePricing)
            AppSplitButton.raw(
              primaryAction.tr(
                context: context,
                namedArgs: {'count': completeCount.toString()},
              ),
              onPressed: onCompletePrices,
              entries: menuEntries,
              menuTooltipKey: menuTooltipKey,
            ),
          if (pendingNewVariantCount > 0) ...[
            SizedBox(height: context.ui.spacing.sm),
            AppText.raw(
              SalesUnitsKeys.pendingNewVariantsBanner.tr(
                context: context,
                namedArgs: {'count': pendingNewVariantCount.toString()},
              ),
            ),
          ],
          SizedBox(height: context.ui.spacing.sm),
          contentBuilder(controller.state, canManagePricing, canViewCosts),
        ],
      );
    },
  );
}
