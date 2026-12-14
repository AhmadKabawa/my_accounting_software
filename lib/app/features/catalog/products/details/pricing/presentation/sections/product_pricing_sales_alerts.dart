import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_status_banners.dart';

class ProductPricingSalesAlerts extends StatelessWidget {
  const ProductPricingSalesAlerts({
    super.key,
    required this.state,
    required this.canManage,
    required this.noRate,
  });

  final ProductPricingState state;
  final bool canManage;
  final bool noRate;

  @override
  Widget build(BuildContext context) {
    final gap = SizedBox(height: context.ui.spacing.sm);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProductPricingSuccessBanner(state: state),
        gap,
        if (!canManage) ...[
          const InlineBanner(
            messageKey: ProductPricingKeys.noPermission,
            variant: InlineBannerVariant.info,
          ),
          gap,
        ],
        if (state.priceAlertsUnavailable) ...[
          const InlineBanner(
            messageKey: ProductPricingKeys.alertsUnavailable,
            variant: InlineBannerVariant.warning,
          ),
          gap,
        ],
        if (state.pricingDetailUnavailable) ...[
          const InlineBanner(
            messageKey: ProductPricingKeys.pricingDetailUnavailable,
            variant: InlineBannerVariant.warning,
          ),
          gap,
        ],
        if (noRate) ...[
          const InlineBanner(
            messageKey: ProductPricingKeys.missingRateWarning,
            variant: InlineBannerVariant.warning,
          ),
          gap,
        ],
      ],
    );
  }
}
