part of 'product_pricing_content.dart';

extension _ProductPricingContentSalesUnitsAlerts
    on _ProductPricingContentState {
  Widget _buildProductPriceAlertsPanel(
    BuildContext context,
    ProductPricingState state,
  ) {
    return Padding(
      padding: EdgeInsets.all(context.ui.spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(
            ProductPricingKeys.alertsPanelTitle,
            type: SalesUnitsTextStyles.sectionTitle,
          ),
          SizedBox(height: context.ui.spacing.sm),
          if (state.priceAlerts.isEmpty)
            AppText(
              state.priceAlertsUnavailable
                  ? ProductPricingKeys.alertsUnavailable
                  : ProductPricingKeys.noPriceAlerts,
            )
          else
            Expanded(
              child: ListView.separated(
                itemCount: state.priceAlerts.length,
                separatorBuilder: (context, _) =>
                    Divider(height: context.ui.spacing.xs),
                itemBuilder: (context, index) {
                  final alert = state.priceAlerts[index];
                  final matchingLists = state.priceLists.where(
                    (list) => list.id == alert.priceListId,
                  );
                  final priceListName = matchingLists.isEmpty
                      ? alert.priceListId.toString()
                      : matchingLists.first.name;
                  final title = switch (alert.alertType) {
                    'below_cost' => ProductPricingKeys.alertBelowCost.tr(
                      context: context,
                    ),
                    'below_margin' => ProductPricingKeys.alertBelowMargin.tr(
                      context: context,
                    ),
                    'rule_difference' =>
                      ProductPricingKeys.alertRuleDifference.tr(
                        context: context,
                      ),
                    _ => ProductPricingKeys.alertCheckSkipped.tr(
                      context: context,
                    ),
                  };
                  final detail = [
                    priceListName,
                    '#${alert.variantId}',
                    alert.status,
                  ].join(' · ');
                  return ListTile(
                    dense: true,
                    title: Text(title),
                    subtitle: Text(detail),
                    trailing:
                        alert.difference == null && alert.effectivePrice == null
                        ? null
                        : Text(alert.difference ?? alert.effectivePrice!),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
