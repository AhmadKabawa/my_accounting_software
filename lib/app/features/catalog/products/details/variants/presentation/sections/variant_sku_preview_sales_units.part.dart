part of 'variant_sku_preview.dart';

extension _VariantsContentSalesUnits on _VariantsContentState {
  Widget _buildWithSalesUnitsQuery(BuildContext context) {
    final controller = widget.scope.salesUnitsViewController;
    if (controller == null) {
      return _buildForQuery(context, const SalesUnitsQuery(), null);
    }
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => _buildForQuery(
        context,
        controller.state.query,
        controller.state.viewMode,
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
      const matrixAvailable = true;
      final viewMode = sharedViewMode ?? _viewMode;
      final effectiveViewMode =
          viewMode == AppViewMode.grid && !matrixAvailable
              ? AppViewMode.table
              : viewMode;
      final canManage = widget.canManage;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.scope.salesUnitsViewController == null) ...[
            AppText(
              ProductVariantsKeys.variantsDescription,
              type: AppTextType.bodyMedium,
            ),
            SizedBox(height: context.ui.spacing.xs),
          ],
          AppText(
            SalesUnitsKeys.draftSaveNotice,
            type: AppTextType.bodySmall,
            color: context.ui.theme.colors.onSurfaceVariant,
          ),
          SizedBox(height: context.ui.spacing.md),
          // Without the shared toolbar (standalone block) keep a local switcher.
          if (widget.scope.salesUnitsViewController == null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ViewModeSwitcher(
              modes: matrixAvailable
                  ? const [AppViewMode.grid, AppViewMode.table]
                  : const [AppViewMode.table],
              selected: effectiveViewMode,
              labelBuilder: (mode) => mode == AppViewMode.grid
                  ? ProductVariantsKeys.generateVariants
                  : ProductVariantsKeys.listView,
              iconBuilder: (mode) => mode == AppViewMode.grid
                  ? AppIcons.gridView
                  : AppIcons.tableView,
              onChanged: (mode) {
                _setViewMode(mode);
              },
            ),
          ),
          if (effectiveViewMode == AppViewMode.grid) ...[
            VariantMatrixPanel(
              productId: widget.cubit.productId,
              colors: state.colors,
              sizes: state.sizes,
              rows: state.rows,
              modelCode: state.modelCode,
              units: state.units,
              selectedUnitId: state.selectedUnitId,
              enabled: canManage,
              onUnitChanged: widget.cubit.selectUnitForNew,
              onSelectionChanged: widget.cubit.syncMatrixSelection,
            ),
            for (final row in rows) ...[
              SizedBox(height: context.ui.spacing.md),
              VariantRowCard(
                key: ValueKey('variant-${row.key}'),
                row: row,
                state: state,
                cubit: widget.cubit,
                readOnly: !canManage,
              ),
            ],
          ],
          if (effectiveViewMode == AppViewMode.table)
            _buildVariantTable(context, state, rows, canManage),
        ],
      );
    },
  );
}
