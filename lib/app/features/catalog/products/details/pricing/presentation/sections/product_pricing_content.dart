import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_header.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_rules_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_summary.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_variants_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class ProductPricingContent extends StatelessWidget {
  const ProductPricingContent({super.key, required this.scope});
  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) {
    final access = sl<AccessCubit>();
    final canManage = access.can(const Permission('pricing.manage'));
    final canViewCosts = access.can(const Permission('costs.view')) ||
        access.can(const Permission('costs.manage'));
    final canManageCosts = access.can(const Permission('costs.manage'));
    return BlocBuilder<ProductPricingCubit, ProductPricingState>(
      builder: (context, state) => _content(
        context, state, canManage, canViewCosts, canManageCosts,
      ),
    );
  }

  Widget _content(
    BuildContext context,
    ProductPricingState state,
    bool canManage,
    bool canViewCosts,
    bool canManageCosts,
  ) {
    final cubit = context.read<ProductPricingCubit>();
    if (state.loading && state.priceLists.isEmpty) {
      return const Center(child: AppLoadingIndicator());
    }
    if (state.failure != null && state.priceLists.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(state.failure!.messageKey),
          AppButton(ProductPricingKeys.retry, onPressed: cubit.load),
        ],
      );
    }
    if (state.priceLists.isEmpty) {
      return const InlineBanner(
        messageKey: ProductPricingKeys.noLists,
        variant: InlineBannerVariant.warning,
      );
    }
    return _pricingBody(
      context, state, canManage, canViewCosts, canManageCosts,
    );
  }

  Widget _pricingBody(
    BuildContext context,
    ProductPricingState state,
    bool canManage,
    bool canViewCosts,
    bool canManageCosts,
  ) {
    final modelPrice = ProductPricingFormatters.inferModelPrice(state.variants);
    final noRate = state.exchangeRate == null ||
        state.variants.any((row) => row.priceSource.toUpperCase() == 'NO_RATE');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!canManage)
          const InlineBanner(
            messageKey: ProductPricingKeys.noPermission,
            variant: InlineBannerVariant.info,
          ),
        ProductPricingHeader(
          state: state,
          onPriceListChanged: context.read<ProductPricingCubit>().selectPriceList,
        ),
        ProductPricingSummary(state: state, canViewCosts: canViewCosts),
        if (noRate)
          const InlineBanner(
            messageKey: ProductPricingKeys.missingRateWarning,
            variant: InlineBannerVariant.warning,
          ),
        if (state.failure != null)
          InlineBanner(
            messageKey: state.failure!.messageKey,
            variant: InlineBannerVariant.error,
          ),
        _successBanner(state),
        _ruleOutcomeBanner(context, state),
        if (state.rulePricingUnavailable || state.applicableRulesUnavailable)
          const InlineBanner(
            messageKey: ProductPricingKeys.ruleDataUnavailable,
            variant: InlineBannerVariant.warning,
          ),
        if (canManageCosts && canViewCosts && state.baseCurrency == null)
          const InlineBanner(
            messageKey: ProductPricingKeys.noBaseCurrency,
            variant: InlineBannerVariant.warning,
          ),
        ProductPricingRulesSection(
          state: state,
          productId: scope.productId!,
          canManage: canManage,
        ),
        ProductPricingVariantsSection(
          state: state,
          canManage: canManage,
          canViewCosts: canViewCosts,
          canManageCosts: canManageCosts,
          modelPrice: modelPrice,
        ),
      ],
    );
  }

  Widget _successBanner(ProductPricingState state) => switch (state.successMessage) {
    ProductPricingSuccess.pricesSaved => const InlineBanner(
      messageKey: ProductPricingKeys.saveSuccess,
      variant: InlineBannerVariant.success,
    ),
    ProductPricingSuccess.automaticRestored => const InlineBanner(
      messageKey: ProductPricingKeys.clearSuccess,
      variant: InlineBannerVariant.success,
    ),
    ProductPricingSuccess.costSaved => const InlineBanner(
      messageKey: ProductPricingKeys.costSaved,
      variant: InlineBannerVariant.success,
    ),
    null => const SizedBox.shrink(),
  };

  Widget _ruleOutcomeBanner(BuildContext context, ProductPricingState state) {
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
        namedArgs: {'rule': outcome.winningRuleName ?? ProductPricingKeys.notAvailable.tr(context: context)},
      ),
    );
  }
}
