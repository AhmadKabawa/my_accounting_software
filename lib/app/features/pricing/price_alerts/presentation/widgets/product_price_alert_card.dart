import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/pricing/price_alerts/domain/product_price_alerts.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

import 'price_alert_labels.dart';

/// One product: closed it summarises, open it lists the affected variants.
class ProductPriceAlertCard extends StatefulWidget {
  const ProductPriceAlertCard({
    super.key,
    required this.product,
    this.baseCurrencyCode,
    this.onFixPrice,
  });

  final ProductPriceAlerts product;
  final String? baseCurrencyCode;
  final VoidCallback? onFixPrice;

  @override
  State<ProductPriceAlertCard> createState() => _ProductPriceAlertCardState();
}

class _ProductPriceAlertCardState extends State<ProductPriceAlertCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final gap = AppSpacing.sm.of(context);
    return Card(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.md.of(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText.raw(
              product.productName,
              type: AppTextType.titleMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            AppText.raw(
              PricingKeys.alertAffectedVariants.tr(
                context: context,
                namedArgs: {'count': '${product.variantCount}'},
              ),
            ),
            SizedBox(height: gap),
            Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final entry in product.typeCounts.entries)
                  AppBadge(
                    label: PricingKeys.alertTypeCount,
                    labelArgs: {
                      'type': priceAlertTypeKey(entry.key).tr(context: context),
                      'count': '${entry.value}',
                    },
                    tone: priceAlertTone(entry.key),
                  ),
              ],
            ),
            SizedBox(height: gap),
            Wrap(
              spacing: gap,
              runSpacing: gap,
              alignment: WrapAlignment.end,
              children: [
                AppButton(
                  _open
                      ? PricingKeys.alertHideVariants
                      : PricingKeys.alertShowVariants,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => setState(() => _open = !_open),
                ),
                if (widget.onFixPrice != null)
                  AppButton(
                    PricingKeys.alertFixPrice,
                    onPressed: widget.onFixPrice,
                  ),
              ],
            ),
            if (_open)
              for (final row in product.alerts) ...[
                const Divider(),
                _VariantAlert(row: row, base: widget.baseCurrencyCode),
              ],
          ],
        ),
      ),
    );
  }
}

class _VariantAlert extends StatelessWidget {
  const _VariantAlert({required this.row, this.base});

  final PriceAlertRow row;
  final String? base;

  @override
  Widget build(BuildContext context) {
    final name = row.variantName?.trim() ?? '';
    final facts = <(PricingKeys, String)>[
      if (row.effectivePrice != null)
        (
          PricingKeys.alertEffectivePrice,
          _money(row.effectivePrice!, row.currencyCode),
        ),
      if (row.fixedAmount != null)
        (
          PricingKeys.alertFixedPrice,
          _money(row.fixedAmount!, row.fixedCurrencyCode),
        ),
      if (row.rulePrice != null)
        (PricingKeys.alertRulePrice, _money(row.rulePrice!, row.currencyCode)),
      if (row.difference != null)
        (
          PricingKeys.alertDifference,
          _money(row.difference!, row.currencyCode),
        ),
      if (row.costBase != null)
        (PricingKeys.alertCostBase, _money(row.costBase!, base)),
      if (row.marginPercent != null)
        (
          PricingKeys.alertMargin,
          '\u2066${row.marginPercent}% / ${row.minMarginPercent ?? PricingKeys.notAvailable.tr(context: context)}%\u2069',
        ),
    ];
    final gap = AppSpacing.sm.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: gap,
          runSpacing: gap,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (name.isNotEmpty)
              AppText.raw(name, type: AppTextType.titleSmall),
            Text(row.sku, textDirection: TextDirection.ltr),
            AppBadge(
              label: priceAlertTypeKey(row.alertType),
              tone: priceAlertTone(row.alertType),
              size: AppBadgeSize.small,
            ),
            if (row.alertType == 'CHECK_SKIPPED')
              AppBadge(
                label: priceAlertStatusKey(row.status),
                size: AppBadgeSize.small,
              ),
          ],
        ),
        SizedBox(height: AppSpacing.xs.of(context)),
        Wrap(
          spacing: AppSpacing.md.of(context),
          runSpacing: AppSpacing.xs.of(context),
          children: [
            for (final (label, value) in facts)
              AppText.raw('${label.tr(context: context)}: $value'),
          ],
        ),
      ],
    );
  }

  // Isolated LTR so signs and codes keep their order inside Arabic text.
  static String _money(String amount, String? code) =>
      '\u2066$amount ${code ?? ''}\u2069';
}
