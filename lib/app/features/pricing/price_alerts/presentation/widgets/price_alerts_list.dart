import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/pricing/price_alerts/domain/product_price_alerts.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

import 'product_price_alert_card.dart';

class PriceAlertsList extends StatelessWidget {
  const PriceAlertsList({
    super.key,
    required this.products,
    this.baseCurrencyCode,
    this.onFixPrice,
    this.onLoadMore,
  });

  final List<ProductPriceAlerts> products;
  final String? baseCurrencyCode;
  final ValueChanged<ProductPriceAlerts>? onFixPrice;
  final VoidCallback? onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return const Center(child: AppText(PricingKeys.alertsEmpty));
    }
    return ListView.builder(
      padding: EdgeInsets.all(AppSpacing.md.of(context)),
      itemCount: products.length + (onLoadMore != null ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == products.length) {
          return Center(
            child: AppButton(PricingKeys.alertLoadMore, onPressed: onLoadMore),
          );
        }
        final product = products[index];
        return ProductPriceAlertCard(
          key: ValueKey(product.productId),
          product: product,
          baseCurrencyCode: baseCurrencyCode,
          onFixPrice: onFixPrice == null ? null : () => onFixPrice!(product),
        );
      },
    );
  }
}
