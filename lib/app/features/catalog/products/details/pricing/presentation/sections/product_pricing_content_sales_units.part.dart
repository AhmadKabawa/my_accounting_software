part of 'product_pricing_content.dart';

extension _ProductPricingContentSalesUnits on _ProductPricingContentState {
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
    final requestedPriceListIds = query?.priceListIds ?? const <int>{};
    if (requestedPriceListIds.isNotEmpty) {
      final currentSelectedId = state.selectedPriceList?.id;
      final requestedPriceListId =
          currentSelectedId != null &&
              requestedPriceListIds.contains(currentSelectedId)
          ? currentSelectedId
          : requestedPriceListIds.first;
      final requestedLists = state.priceLists
          .where((list) => list.id == requestedPriceListId)
          .toList(growable: false);
      if (requestedLists.isNotEmpty &&
          state.selectedPriceList?.id != requestedLists.first.id) {
        final requestedList = requestedLists.first;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          unawaited(cubit.selectPriceList(requestedList));
        });
      }
    }
    final colorNamesByKey = SalesUnitsVariantLabels.colors(widget.scope);
    final sizeNamesById = SalesUnitsVariantLabels.sizes(widget.scope);
    final visibleState = query == null
        ? state
        : state.copyWith(
            variants: SalesUnitsPriceFilters.applyRows(
              state.variants,
              query: query,
              canViewCosts: canViewCosts,
              colorNamesByKey: colorNamesByKey,
              sizeNamesById: sizeNamesById,
              priceAlertVariantIds: {
                for (final alert in state.priceAlerts)
                  if (requestedPriceListIds.isEmpty ||
                      requestedPriceListIds.contains(alert.priceListId))
                    alert.variantId,
              },
            ),
          );
    final usesSharedTable = widget.scope.salesUnitsTableController != null;
    if (!usesSharedTable && state.loading && state.priceLists.isEmpty) {
      return const Center(child: AppLoadingIndicator());
    }
    if (!usesSharedTable && state.failure != null && state.priceLists.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(state.failure!.messageKey),
          AppButton(ProductPricingKeys.retry, onPressed: cubit.load),
        ],
      );
    }
    if (state.priceLists.isEmpty && !state.loading && state.failure == null) {
      return const InlineBanner(
        messageKey: ProductPricingKeys.noLists,
        variant: InlineBannerVariant.warning,
      );
    }
    return _pricingBody(
      context,
      visibleState,
      canManage,
      canViewCatalog,
      canViewCosts,
      canManageCosts,
    );
  }
}
