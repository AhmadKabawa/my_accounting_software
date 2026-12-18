part of 'product_pricing_overview_section.dart';

extension _OverviewContentPart on _OverviewState {
  Widget _buildContent(BuildContext context) {
    final cubit = context.read<ProductPricingCubit>();
    final query = widget.salesUnitsQuery;
    final rows = widget.showLocalFilters
        ? state.variants.where(_matches).toList()
        : query == null
        ? state.variants
        : SalesUnitsPriceFilters.applyRows(
            state.variants,
            query: query,
            canViewCosts: widget.canViewCosts,
            colorNamesByKey: widget.colorNamesByKey,
            sizeNamesById: widget.sizeNamesById,
          );
    final visibleRows =
        query?.variantRecord == SalesUnitsVariantRecordFilter.draft
        ? <ProductVariantPricing>[]
        : rows
              .where(
                (row) =>
                    query?.brokenReferenceOnly != true ||
                    row.colorName == null ||
                    row.sizeName == null,
              )
              .toList();
    final tableRows = <SalesUnitsTableRow<Object>>[
      for (final row in visibleRows)
        SalesUnitsTableRow<Object>(
          key: SavedSalesUnitsRowKey(row.variantId),
          data: row,
          isActive: row.isActive,
          identityLabel: [
            row.colorName ?? '',
            row.sizeName ?? '',
            row.sku,
          ].where((value) => value.isNotEmpty).join(' · '),
          colorName: row.colorName,
          sizeName: row.sizeName,
          sku: row.sku,
          price: row.effectivePrice,
          priceSource: row.priceSource,
          quantity: row.quantityOnHand,
          cost: row.averageCost ?? row.lastPurchaseCost,
          averageCost: row.averageCost,
          lastPurchaseCost: row.lastPurchaseCost,
          margin: row.profitMargin,
        ),
      for (final draft in widget.pendingDraftRows)
        if (_draftMatchesSharedQuery(draft, query))
          SalesUnitsTableRow<Object>(
            key: DraftSalesUnitsRowKey(
              draft['temp_id']?.toString() ?? draft['key']?.toString() ?? '',
            ),
            data: draft,
            isActive: draft['is_active'] != false,
            identityLabel: [
              draft['product_color_name']?.toString() ?? '',
              draft['size_name']?.toString() ?? '',
              draft['sku']?.toString() ?? '',
            ].where((value) => value.isNotEmpty).join(' · '),
            colorName: draft['product_color_name']?.toString(),
            sizeName: draft['size_name']?.toString(),
            sku: draft['sku']?.toString(),
            variantName: draft['variant_name']?.toString(),
            isDefault: draft['is_default'] == true,
          ),
    ];
    final selectedListIds = query?.priceListIds ?? const <int>{};
    final displayedLists = selectedListIds.isEmpty
        ? state.priceLists
        : state.priceLists
              .where((list) => selectedListIds.contains(list.id))
              .toList(growable: false);
    final sharedColumnSet = _sharedColumnSet(context, displayedLists);
    final gap = SizedBox(height: context.ui.spacing.sm);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(
          ProductPricingKeys.overview,
          type: SalesUnitsTextStyles.sectionTitle,
        ),
        gap,
        if (widget.unified) ...[
          AppChipSelect<String>(
            multiple: false,
            options: [
              for (final (value, key) in const [
                ('price', ProductPricingKeys.price),
                ('data', ProductPricingKeys.viewData),
                ('barcode', ProductPricingKeys.viewBarcode),
                ('quantity', ProductPricingKeys.viewQuantity),
              ])
                AppChipOption(
                  value: value,
                  label: key.tr(context: context),
                ),
            ],
            selected: {_view},
            onChanged: (values) =>
                _updateState(() => _view = values.firstOrNull ?? _view),
          ),
          gap,
        ],
        if (widget.showLocalFilters) ...[
          AppTextField(
            controller: _search,
            labelKey: ProductPricingKeys.searchVariants,
            onChanged: (_) => _updateState(() {}),
          ),
          gap,
          AppChipSelect<String>(
            multiple: false,
            options: [
              AppChipOption(
                value: 'all',
                label: ProductPricingKeys.filterAll.tr(context: context),
              ),
              AppChipOption(
                value: 'missing',
                label: ProductPricingKeys.missingPriceTitle.tr(
                  context: context,
                ),
              ),
              if (widget.canViewCosts)
                AppChipOption(
                  value: 'below',
                  label: ProductPricingKeys.belowCostTitle.tr(context: context),
                ),
            ],
            selected: {_filter},
            onChanged: (values) =>
                _updateState(() => _filter = values.firstOrNull ?? 'all'),
          ),
          gap,
        ],
        if (state.failure != null && widget.tableController == null) ...[
          InlineBanner(
            messageKey: state.failure!.messageKey,
            variant: InlineBannerVariant.error,
          ),
          gap,
        ],
        if (widget.tableController != null)
          SalesUnitsTable<SalesUnitsTableRow<Object>>(
            tab: SalesUnitsTab.price,
            columnSet: sharedColumnSet,
            rows: tableRows,
            rowKeyFor: (row) => row.key,
            controller: widget.tableController!,
            loading: state.loading,
            onRowTap: (row) => widget.tableController!.viewController
                .openVariantDetails(row.key.value),
            errorState: state.failure == null
                ? null
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InlineBanner(
                        messageKey: state.failure!.messageKey,
                        variant: InlineBannerVariant.error,
                      ),
                      AppButton(
                        ProductPricingKeys.retry,
                        size: AppButtonSize.small,
                        onPressed: cubit.load,
                      ),
                    ],
                  ),
            selectionEnabled:
                widget.sharedSelectionEnabled ??
                (widget.onSelectionChanged != null),
            onSelectionChanged: widget.onSelectionChanged == null
                ? null
                : (ids) => widget.onSelectionChanged!(
                    ids
                        .map((id) => SalesUnitsRowKey.tryParse(id.toString()))
                        .whereType<SavedSalesUnitsRowKey>()
                        .map((key) => key.id)
                        .toSet(),
                  ),
            rowActionsBuilder: widget.rowActionsBuilder == null
                ? null
                : (context, row) {
                    final data = row.data;
                    if (data is! ProductVariantPricing)
                      return const SizedBox.shrink();
                    return widget.rowActionsBuilder!(context, data);
                  },
          )
        else
          AppDataView<ProductVariantPricing>(
            columns: _columns(context, displayedLists),
            rows: visibleRows,
            rowId: (row) => row.variantId,
            loading: state.loading,
            selectedIds: (widget.selectedIds ?? state.selectedVariantIds)
                .map<Object>((id) => id)
                .toSet(),
            onSelectionChanged: !widget.showLocalFilters
                ? (widget.onSelectionChanged == null
                      ? null
                      : (ids) => widget.onSelectionChanged!(ids.cast<int>()))
                : widget.canManage || widget.unified
                ? (ids) => cubit.setSelectedVariantIds(ids.cast<int>())
                : null,
            rowActionsBuilder: widget.rowActionsBuilder,
            emptyState: const AppEmptyState(
              icon: AppIcons.products,
              titleKey: ProductPricingKeys.noVariants,
              descriptionKey: ProductPricingKeys.noVariantsDescription,
            ),
          ),
      ],
    );
  }
}
