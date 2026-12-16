part of 'product_quantity_sales_units_tab.dart';

extension _QuantityTabContentPart on ProductQuantitySalesUnitsTab {
  bool _draftMatchesQuery(Map<String, Object?> row, SalesUnitsQuery query) {
    final values = [
      row['product_color_name']?.toString() ?? '',
      row['size_name']?.toString() ?? '',
      row['sku']?.toString() ?? '',
      row['variant_name']?.toString() ?? '',
    ];
    final search = query.search.trim().toLowerCase();
    if (search.isNotEmpty &&
        !values.any((value) => value.toLowerCase().contains(search))) {
      return false;
    }
    final colorId = row['product_color_id']?.toString();
    final colorTempId = row['product_color_temp_id']?.toString();
    if (query.colorKey != null &&
        query.colorKey != 'id:$colorId' &&
        query.colorKey != 'draft:$colorTempId' &&
        query.colorKey != colorId &&
        query.colorKey != colorTempId) {
      return false;
    }
    if (query.sizeId != null &&
        row['size_id']?.toString() != query.sizeId.toString()) {
      return false;
    }
    if (query.brokenReferenceOnly &&
        (row['product_color_name']?.toString().isNotEmpty ?? false) &&
        (row['size_name']?.toString().isNotEmpty ?? false)) {
      return false;
    }
    final active = row['is_active'] != false;
    if (query.status == SalesUnitsStatusFilter.active && !active) return false;
    if (query.status == SalesUnitsStatusFilter.inactive && active) return false;
    return true;
  }

  Widget _buildContent(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      if (!canViewInventory) {
        return const InlineBanner(
          messageKey: SalesUnitsKeys.quantityPermissionDenied,
          variant: InlineBannerVariant.warning,
        );
      }
      final query = controller.state.query;
      final List<ProductVariantPricing> rows =
          SalesUnitsQuantityFilters.applyRows(
        state.variants,
        query: query,
        colorNamesByKey: colorNamesByKey,
        sizeNamesById: sizeNamesById,
      );
      if (state.loading && state.variants.isEmpty && pendingDraftRows.isEmpty) {
        return const AppSkeleton.tableRow(columns: 2);
      }
      if (state.failure != null && state.variants.isEmpty && pendingDraftRows.isEmpty) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InlineBanner(
              messageKey: state.failure!.messageKey,
              variant: InlineBannerVariant.error,
            ),
            SizedBox(height: context.ui.spacing.sm),
            AppButton(ProductPricingKeys.retry, onPressed: onRetry),
          ],
        );
      }
      final visibleRows = query.variantRecord == SalesUnitsVariantRecordFilter.draft
          ? <ProductVariantPricing>[]
          : rows.where((row) =>
              !query.brokenReferenceOnly ||
              row.colorName == null || row.sizeName == null).toList();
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
            quantity: row.quantityOnHand,
          ),
        for (final draft in pendingDraftRows)
          if (_draftMatchesQuery(draft, query))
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
            ),
      ];
      Widget buildQuantityCard(
        BuildContext context,
        ProductVariantPricing row,
      ) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText.raw(
            '${row.colorName ?? ''} · ${row.sizeName ?? ''}',
            type: AppTextType.titleSmall,
          ),
          SizedBox(height: context.ui.spacing.xs),
          AppText.raw(row.sku, type: AppTextType.bodySmall),
          SizedBox(height: context.ui.spacing.xs),
          AppText.raw(
            row.quantityOnHand ??
                ProductPricingKeys.notAvailable.tr(context: context),
          ),
        ],
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.failure != null) ...[
            InlineBanner(
              messageKey: state.failure!.messageKey,
              variant: InlineBannerVariant.error,
            ),
            SizedBox(height: context.ui.spacing.sm),
          ],
          const AppText(SalesUnitsKeys.readOnlyTabNotice),
          if (pendingNewVariantCount > 0) ...[
            SizedBox(height: context.ui.spacing.xs),
            InlineBanner(
              messageKey: SalesUnitsKeys.pendingNewVariantsBanner,
              messageArgs: {
                'count': pendingNewVariantCount.toString(),
              },
              variant: InlineBannerVariant.info,
            ),
          ],
          SizedBox(height: context.ui.spacing.sm),
          if (visibleRows.isNotEmpty) ...[
            ProductQuantityMatrixSection(
              rows: rows,
              unavailableLabel: ProductPricingKeys.notAvailable.tr(
                context: context,
              ),
            ),
            SizedBox(height: context.ui.spacing.md),
          ],
          if (tableController != null)
            SalesUnitsTable<SalesUnitsTableRow<Object>>(
              tab: SalesUnitsTab.quantity,
              columnSet: VariantsBarcodeQuantityColumnSets.quantity(),
              rows: tableRows,
              rowKeyFor: (row) => row.key,
              controller: tableController!,
              loading: state.loading,
              selectionEnabled: false,
              viewMode: controller.state.viewMode ?? AppViewMode.table,
              gridItemBuilder: (context, row) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText.raw(row.identityLabel, type: AppTextType.titleSmall),
                  SizedBox(height: context.ui.spacing.xs),
                  AppText.raw(
                    row.quantity ?? ProductPricingKeys.notAvailable.tr(context: context),
                  ),
                ],
              ),
            )
          else
            AppDataView<ProductVariantPricing>(
              mode: controller.state.viewMode ?? AppViewMode.table,
              cardBuilder: buildQuantityCard,
              gridItemBuilder: buildQuantityCard,
              columns: [
                DataTableColumn<ProductVariantPricing>(
                  labelKey: SalesUnitsKeys.tabVariants,
                  priority: DataTableColumnPriority.primary,
                  flex: 2,
                  cellBuilder: (context, row) => AppText.raw(
                    '${row.colorName ?? ''} · ${row.sizeName ?? ''}\\n${row.sku}',
                  ),
                ),
                DataTableColumn<ProductVariantPricing>(
                  labelKey: SalesUnitsKeys.availableQtyColumn,
                  numeric: true,
                  cellBuilder: (context, row) => AppText.raw(
                    row.quantityOnHand ??
                        ProductPricingKeys.notAvailable.tr(context: context),
                  ),
                ),
              ],
              rows: visibleRows,
              rowId: (row) => row.variantId,
              loading: state.loading,
              emptyState: const AppEmptyState(
                icon: AppIcons.info,
                titleKey: SalesUnitsKeys.tabQuantity,
                descriptionKey: SalesUnitsKeys.readOnlyTabNotice,
              ),
            )
        ],
      );
    },
  );
}
