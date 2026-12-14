import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_collapsible/app_collapsible.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/actions/pricing_price_cards_print_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_header.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_status_banners.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_rules_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_summary.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_variants_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_overview_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_matrix_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_market_cost_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_price_filters.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';

class ProductPricingContent extends StatefulWidget {
  const ProductPricingContent({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  State<ProductPricingContent> createState() => _ProductPricingContentState();
}

class _ProductPricingContentState extends State<ProductPricingContent> {
  @override
  Widget build(BuildContext context) {
    final access = sl<AccessCubit>();
    final canManage = access.can(const Permission('pricing.manage'));
    final canViewCatalog = access.can(const Permission('catalog.manage'));
    final canViewCosts = access.can(const Permission('costs.view'));
    final canManageCosts = access.can(const Permission('costs.manage'));
    final controller = widget.scope.salesUnitsViewController;
    if (controller == null) {
      return BlocBuilder<ProductPricingCubit, ProductPricingState>(
        builder: (context, state) => _content(
          context,
          state,
          canManage,
          canViewCatalog,
          canViewCosts,
          canManageCosts,
          null,
        ),
      );
    }
    return BlocBuilder<SalesUnitsViewController, SalesUnitsViewState>(
      bloc: controller,
      builder: (context, viewState) =>
          BlocBuilder<ProductPricingCubit, ProductPricingState>(
            builder: (context, state) => _content(
              context,
              state,
              canManage,
              canViewCatalog,
              canViewCosts,
              canManageCosts,
              viewState.query,
            ),
          ),
    );
  }

  Widget _content(
    BuildContext context,
    ProductPricingState state,
    bool canManage,
    bool canViewCatalog,
    bool canViewCosts,
    bool canManageCosts,
    SalesUnitsQuery? query,
  ) {
    if (!canManage && !canViewCatalog && !canViewCosts) {
      return const InlineBanner(
        messageKey: ProductPricingKeys.noPermission,
        variant: InlineBannerVariant.warning,
      );
    }
    final cubit = context.read<ProductPricingCubit>();
    final requestedPriceListId = query?.priceListId;
    if (requestedPriceListId != null) {
      final requestedList = state.priceLists
          .where((list) => list.id == requestedPriceListId)
          .firstOrNull;
      if (requestedList != null &&
          state.selectedPriceList?.id != requestedList.id) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          unawaited(cubit.selectPriceList(requestedList));
        });
      }
    }
    final visibleState = query == null
        ? state
        : state.copyWith(
            variants: SalesUnitsPriceFilters.applyRows(
              state.variants,
              query: query,
              canViewCosts: canViewCosts,
            ),
          );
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
      context, visibleState, canManage, canViewCosts, canManageCosts,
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
    final gap = SizedBox(height: context.ui.spacing.md);
    final rulesUnavailable =
        state.rulePricingUnavailable || state.applicableRulesUnavailable;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.failure != null) ...[
          InlineBanner(
            messageKey: state.failure!.messageKey,
            variant: InlineBannerVariant.error,
          ),
          gap,
        ],
        ProductPricingSuccessBanner(state: state),
        if (!canManage)
          const InlineBanner(
            messageKey: ProductPricingKeys.noPermission,
            variant: InlineBannerVariant.info,
          ),
        if (state.priceAlertsUnavailable)
          const InlineBanner(
            messageKey: ProductPricingKeys.alertsUnavailable,
            variant: InlineBannerVariant.warning,
          ),
        if (state.pricingDetailUnavailable)
          const InlineBanner(
            messageKey: ProductPricingKeys.pricingDetailUnavailable,
            variant: InlineBannerVariant.warning,
          ),
        if (noRate)
          const InlineBanner(
            messageKey: ProductPricingKeys.missingRateWarning,
            variant: InlineBannerVariant.warning,
          ),
        ProductPricingSummary(state: state, canViewCosts: canViewCosts),
        gap,
        ProductPricingOverviewSection(
          state: state,
          canManage: canManage,
          canViewCosts: canViewCosts,
        ),
        gap,
        AppCollapsible(
          header: const AppText(
            ProductPricingKeys.listTools,
            type: AppTextType.titleMedium,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProductPricingHeader(
                state: state,
                onPriceListChanged: (list) {
                  unawaited(cubit.selectPriceList(list));
                  widget.scope.salesUnitsViewController?.setPriceListFilter(
                    list.id,
                  );
                },
                onToggleBaseCurrency: context.read<ProductPricingCubit>().toggleBaseCurrencyPrices,
                onPrintPriceCards: PricingPriceCardsPrintAction.isSupported
                    ? () => PricingPriceCardsPrintAction.show(
                          context,
                          scope: widget.scope,
                          state: state,
                        )
                    : null,
                priceCardsUnsupported: !PricingPriceCardsPrintAction.isSupported,
              ),
              gap,
              if (state.showBaseCurrencyPrices)
                const InlineBanner(
                  messageKey: ProductPricingKeys.baseCurrencyReadOnly,
                  variant: InlineBannerVariant.info,
                ),
              ProductPricingMatrixSection(
                state: state,
                canManage: canManage && !state.showBaseCurrencyPrices,
              ),
              gap,
              ProductPricingVariantsSection(
                state: state,
                canManage: canManage && !state.showBaseCurrencyPrices,
                canViewCosts: false,
                canManageCosts: false,
                modelPrice: modelPrice,
              ),
              gap,
              if (rulesUnavailable)
                const InlineBanner(
                  messageKey: ProductPricingKeys.ruleDataUnavailable,
                  variant: InlineBannerVariant.warning,
                ),
              ProductPricingRuleOutcomeBanner(state: state),
              ProductPricingRulesSection(
                state: state,
                productId: widget.scope.productId!,
                canManage: canManage,
              ),
            ],
          ),
        ),
        if (canViewCosts)
          AppCollapsible(
            header: const AppText(
              ProductPricingKeys.costsTab,
              type: AppTextType.titleMedium,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (canManageCosts && state.baseCurrency == null)
                  const InlineBanner(
                    messageKey: ProductPricingKeys.noBaseCurrency,
                    variant: InlineBannerVariant.warning,
                  ),
                ProductMarketCostSection(state: state, canManage: canManageCosts),
                gap,
                ProductPricingVariantsSection(
                  state: state,
                  canManage: false,
                  canViewCosts: true,
                  canManageCosts: canManageCosts,
                  modelPrice: null,
                  showCostsOnly: true,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
