part of 'variant_sku_preview.dart';

extension _VariantsContentSalesUnits on _VariantsContentState {
  Widget _buildWithSalesUnitsQuery(BuildContext context) {
    final controller = widget.scope.salesUnitsViewController;
    if (controller == null) {
      return _buildForQuery(context, const SalesUnitsQuery(), null);
    }
    return BlocBuilder<SalesUnitsViewController, SalesUnitsViewState>(
      bloc: controller,
      builder: (context, viewState) => _buildForQuery(
        context,
        viewState.query,
        viewState.viewMode,
      ),
    );
  }

  Widget _buildForQuery(
    BuildContext context,
    SalesUnitsQuery query,
    AppViewMode? sharedViewMode,
  ) => BlocBuilder<VariantsSectionCubit, VariantsSectionState>(
    bloc: widget.cubit,
    builder: (context, state) {
      if (state.status == VariantsLoadStatus.initial ||
          state.status == VariantsLoadStatus.loading) {
        return const Center(child: AppLoadingIndicator());
      }
      if (state.status == VariantsLoadStatus.error) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InlineBanner(
              messageKey:
                  state.failure?.messageKey ?? ProductVariantsKeys.loadFailed,
              variant: InlineBannerVariant.error,
            ),
            SizedBox(height: context.ui.spacing.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(
                ProductVariantsKeys.retry,
                onPressed: widget.cubit.load,
                variant: AppButtonVariant.secondary,
              ),
            ),
          ],
        );
      }

      final rows = SalesUnitsVariantFilters.applyRows(state.rows, state, query);
      final filtered = SalesUnitsVariantFilters.hasActiveFilters(query);
      final colors = filtered
          ? state.colors
              .where((color) => rows.any(
                    (row) =>
                        (color.id != null && row.productColorId == color.id) ||
                        (color.tempId != null &&
                            row.productColorTempId == color.tempId),
                  ))
              .toList(growable: false)
          : state.colors;
      final sizes = filtered
          ? state.sizes
              .where((size) => rows.any((row) => row.sizeId == size.id))
              .toList(growable: false)
          : state.sizes;
      final matrixAvailable = colors.isNotEmpty && sizes.isNotEmpty;
      final viewMode = sharedViewMode ?? _viewMode;
      final effectiveViewMode =
          viewMode == AppViewMode.grid && !matrixAvailable
              ? AppViewMode.table
              : viewMode;
      final canManage = widget.canManage;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(
            ProductVariantsKeys.variantsDescription,
            type: AppTextType.bodyMedium,
          ),
          SizedBox(height: context.ui.spacing.md),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ViewModeSwitcher(
              modes: matrixAvailable
                  ? const [AppViewMode.grid, AppViewMode.table]
                  : const [AppViewMode.table],
              selected: effectiveViewMode,
              labelBuilder: (mode) => mode == AppViewMode.grid
                  ? ProductVariantsKeys.matrixView
                  : ProductVariantsKeys.listView,
              iconBuilder: (mode) => mode == AppViewMode.grid
                  ? AppIcons.gridView
                  : AppIcons.tableView,
              onChanged: (mode) {
                setState(() => _viewMode = mode);
                controller?.setViewMode(mode);
              },
            ),
          ),
          if (effectiveViewMode == AppViewMode.grid)
            VariantMatrixPanel(
              productId: widget.cubit.productId,
              colors: colors,
              sizes: sizes,
              rows: rows,
              modelCode: state.modelCode,
              units: state.units,
              selectedUnitId: state.selectedUnitId,
              enabled: canManage,
              onUnitChanged: widget.cubit.selectUnitForNew,
              onSelectionChanged: widget.cubit.syncMatrixSelection,
            ),
          if (effectiveViewMode == AppViewMode.table)
            AppDataView<VariantDraft>(
              mode: AppViewMode.table,
              rows: rows,
              rowId: (row) => row.key,
              columns: [
                DataTableColumn<VariantDraft>(
                  labelKey: ProductVariantsKeys.variantName,
                  priority: DataTableColumnPriority.primary,
                  cellBuilder: (context, row) => row.variantName.trim().isEmpty
                      ? AppText(
                          ProductVariantsKeys.notSelected,
                          type: AppTextType.bodyMedium,
                        )
                      : AppText.raw(
                          row.variantName,
                          type: AppTextType.bodyMedium,
                        ),
                ),
                DataTableColumn<VariantDraft>(
                  labelKey: ProductVariantsKeys.manualSku,
                  priority: DataTableColumnPriority.secondary,
                  cellBuilder: (context, row) => Directionality(
                    textDirection: TextDirection.ltr,
                    child: AppText.raw(
                      row.sku,
                      type: AppTextType.bodyMedium,
                    ),
                  ),
                ),
                DataTableColumn<VariantDraft>(
                  labelKey: ProductVariantsKeys.chooseColor,
                  priority: DataTableColumnPriority.secondary,
                  cellBuilder: (context, row) =>
                      row.colorName(state) == null
                          ? AppText(
                              ProductVariantsKeys.notSelected,
                              type: AppTextType.bodySmall,
                            )
                          : AppText.raw(
                              row.colorName(state)!,
                              type: AppTextType.bodySmall,
                            ),
                ),
                DataTableColumn<VariantDraft>(
                  labelKey: ProductVariantsKeys.chooseSize,
                  priority: DataTableColumnPriority.secondary,
                  cellBuilder: (context, row) =>
                      row.sizeName(state) == null
                          ? AppText(
                              ProductVariantsKeys.notSelected,
                              type: AppTextType.bodySmall,
                            )
                          : AppText.raw(
                              row.sizeName(state)!,
                              type: AppTextType.bodySmall,
                            ),
                ),
                DataTableColumn<VariantDraft>(
                  labelKey: ProductVariantsKeys.chooseUnit,
                  priority: DataTableColumnPriority.secondary,
                  cellBuilder: (context, row) =>
                      row.unitLabel(state) == null
                          ? AppText(
                              ProductVariantsKeys.notSelected,
                              type: AppTextType.bodySmall,
                            )
                          : AppText.raw(
                              row.unitLabel(state)!,
                              type: AppTextType.bodySmall,
                            ),
                ),
                DataTableColumn<VariantDraft>(
                  labelKey: ProductVariantsKeys.skuStatus,
                  priority: DataTableColumnPriority.secondary,
                  cellBuilder: (context, row) => AppText(
                    variantSkuStatusLabel(row),
                    type: AppTextType.bodySmall,
                  ),
                ),
                DataTableColumn<VariantDraft>(
                  labelKey: ProductVariantsKeys.defaultVariant,
                  priority: DataTableColumnPriority.secondary,
                  cellBuilder: (context, row) => AppText(
                    row.isDefault
                        ? ProductVariantsKeys.defaultVariant
                        : ProductVariantsKeys.notSelected,
                    type: AppTextType.bodySmall,
                  ),
                ),
                DataTableColumn<VariantDraft>(
                  labelKey: ProductVariantsKeys.activeVariant,
                  priority: DataTableColumnPriority.secondary,
                  cellBuilder: (context, row) => AppText(
                    row.isActive
                        ? ProductVariantsKeys.activeVariant
                        : ProductVariantsKeys.inactiveVariant,
                    type: AppTextType.bodySmall,
                  ),
                ),
              ],
              cardBuilder: (context, row) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText.raw(
                    row.variantName.isEmpty
                        ? ProductVariantsKeys.notSelected.en
                        : row.variantName,
                    type: AppTextType.titleSmall,
                  ),
                  SizedBox(height: context.ui.spacing.xs),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: AppText.raw(row.sku, type: AppTextType.bodyMedium),
                  ),
                  SizedBox(height: context.ui.spacing.xs),
                  AppText.raw(
                    '${row.colorName(state) ?? ''} · ${row.sizeName(state) ?? ''} · ${row.unitLabel(state) ?? ''}',
                    type: AppTextType.bodySmall,
                  ),
                  SizedBox(height: context.ui.spacing.xs),
                  AppText(
                    row.isActive
                        ? ProductVariantsKeys.activeVariant
                        : ProductVariantsKeys.inactiveVariant,
                    type: AppTextType.bodySmall,
                  ),
                  SizedBox(height: context.ui.spacing.xs),
                  AppText(
                    row.isDefault
                        ? ProductVariantsKeys.defaultVariant
                        : ProductVariantsKeys.notSelected,
                    type: AppTextType.bodySmall,
                  ),
                ],
              ),
              onRowActivated: (row) => unawaited(
                _openRowEditor(context, row.key, canManage),
              ),
              emptyState: const AppEmptyState(
                icon: AppIcons.products,
                titleKey: ProductVariantsKeys.noVariants,
                descriptionKey: ProductVariantsKeys.variantsDescription,
                compact: true,
              ),
            ),
        ],
      );
    },
  );
}
