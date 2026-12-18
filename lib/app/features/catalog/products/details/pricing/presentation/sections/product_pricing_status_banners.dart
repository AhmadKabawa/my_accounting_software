import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class ProductPricingSuccessBanner extends StatelessWidget {
  const ProductPricingSuccessBanner({super.key, required this.state});

  final ProductPricingState state;

  @override
  Widget build(BuildContext context) => switch (state.successMessage) {
    ProductPricingSuccess.pricesSaved => InlineBanner(
      messageKey: state.successMessageArgs == null
          ? ProductPricingKeys.saveSuccess
          : ProductPricingKeys.saveSuccessWithList,
      messageArgs: state.successMessageArgs,
      variant: InlineBannerVariant.success,
    ),
    ProductPricingSuccess.automaticRestored => InlineBanner(
      messageKey: state.successMessageArgs == null
          ? ProductPricingKeys.clearSuccess
          : ProductPricingKeys.clearSuccessWithList,
      messageArgs: state.successMessageArgs,
      variant: InlineBannerVariant.success,
    ),
    ProductPricingSuccess.marketCostSaved => const InlineBanner(
      messageKey: ProductPricingKeys.marketCostSaved,
      variant: InlineBannerVariant.success,
    ),
    ProductPricingSuccess.costSaved => const InlineBanner(
      messageKey: ProductPricingKeys.costSaved,
      variant: InlineBannerVariant.success,
    ),
    null => const SizedBox.shrink(),
  };
}

class ProductPricingRuleOutcomeBanner extends StatelessWidget {
  const ProductPricingRuleOutcomeBanner({super.key, required this.state});

  final ProductPricingState state;

  @override
  Widget build(BuildContext context) {
    final outcome = state.ruleOutcome;
    if (outcome == null) return const SizedBox.shrink();
    if (outcome.kind == ProductRuleOutcomeKind.won) {
      return const InlineBanner(
        messageKey: ProductPricingKeys.ruleIsWinner,
        variant: InlineBannerVariant.success,
      );
    }
    return AppText.raw(
      ProductPricingKeys.ruleWasOverridden.tr(
        context: context,
        namedArgs: {
          'rule':
              outcome.winningRuleName ??
              ProductPricingKeys.notAvailable.tr(context: context),
        },
      ),
    );
  }
}
