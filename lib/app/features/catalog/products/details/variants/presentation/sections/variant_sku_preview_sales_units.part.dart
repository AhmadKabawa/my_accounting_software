part of 'variant_sku_preview.dart';

extension _VariantsContentSalesUnits on _VariantsContentState {
  Widget _buildWithSalesUnitsQuery(BuildContext context) {
    final controller = widget.scope.salesUnitsViewController;
    if (controller == null) {
      return _buildForQuery(context, const SalesUnitsQuery());
    }
    return AnimatedBuilder(
      animation: controller.queryListenable,
      builder: (context, _) =>
          _buildForQuery(context, controller.queryFor(SalesUnitsTab.variants)),
    );
  }

  Widget _buildForQuery(
    BuildContext context,
    SalesUnitsQuery query,
  ) => BlocBuilder<VariantsSectionCubit, VariantsSectionState>(
    bloc: widget.cubit,
    buildWhen: (previous, current) =>
        previous.status != current.status ||
        previous.failure != current.failure ||
        previous.rows != current.rows ||
        previous.colors != current.colors ||
        previous.sizes != current.sizes ||
        previous.units != current.units ||
        previous.modelCode != current.modelCode ||
        previous.selectedUnitId != current.selectedUnitId ||
        previous.requiresVariantOptionValues !=
            current.requiresVariantOptionValues,
    builder: (context, state) {
      final loading =
          state.status == VariantsLoadStatus.initial ||
          state.status == VariantsLoadStatus.loading;
      final failed = state.status == VariantsLoadStatus.error;
      final canManage = widget.canManage;
      if (loading || failed) {
        final error = failed
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InlineBanner(
                    messageKey:
                        state.failure?.messageKey ??
                        ProductVariantsKeys.loadFailed,
                    variant: InlineBannerVariant.error,
                  ),
                  AppButton(
                    ProductVariantsKeys.retry,
                    size: AppButtonSize.small,
                    onPressed: widget.cubit.load,
                  ),
                ],
              )
            : null;
        if (widget.scope.salesUnitsTableController != null) {
          return _buildVariantTable(
            state,
            const [],
            canManage,
            loading: loading,
            error: error,
          );
        }
        return error ?? const Center(child: AppLoadingIndicator());
      }

      final rows = SalesUnitsVariantFilters.applyRows(state.rows, state, query);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.scope.salesUnitsViewController == null) ...[
            AppText(
              ProductVariantsKeys.variantsDescription,
              type: SalesUnitsTextStyles.cellTitle,
            ),
            SizedBox(height: context.ui.spacing.xs),
          ],
          AppText(
            SalesUnitsKeys.draftSaveNotice,
            type: SalesUnitsTextStyles.description,
            color: context.ui.theme.colors.onSurfaceVariant,
          ),
          SizedBox(height: context.ui.spacing.md),
          _buildVariantTable(state, rows, canManage),
          if (state.rows.any((row) => row.inheritance != null)) ...[
            SizedBox(height: context.ui.spacing.sm),
            const AppText(ProductVariantsKeys.inheritPending),
            if (canManage)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppButton(
                  ProductVariantsKeys.inheritDiscard,
                  onPressed: widget.cubit.clearMatrixInheritance,
                  variant: AppButtonVariant.text,
                ),
              ),
          ],
          Builder(
            builder: (context) {
              final combinationSummary = VariantCombinationCalculator.calculate(
                colors: state.colors,
                sizes: state.sizes,
                rows: state.rows,
              );
              if (_dismissMissingCombinationsForSession ||
                  combinationSummary.totalToGenerate == 0) {
                return const SizedBox.shrink();
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppText.raw(
                    ProductVariantsKeys.missingCombinationCount.tr(
                      context: context,
                      namedArgs: {
                        'count': combinationSummary.totalToGenerate.toString(),
                      },
                    ),
                    type: SalesUnitsTextStyles.description,
                    color: context.ui.theme.colors.onSurfaceVariant,
                  ),
                  SizedBox(height: context.ui.spacing.xs),
                  Wrap(
                    spacing: context.ui.spacing.sm,
                    runSpacing: context.ui.spacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (canManage && !state.requiresVariantOptionValues)
                        VariantMatrixPanel(
                          productId: widget.scope.productId!,
                          colors: state.colors,
                          sizes: state.sizes,
                          rows: state.rows,
                          modelCode: state.modelCode,
                          units: state.units,
                          selectedUnitId: state.selectedUnitId,
                          enabled: true,
                          requiresVariantOptionValues:
                              state.requiresVariantOptionValues,
                          actionLabelKey:
                              ProductVariantsKeys.reviewAndGenerateMissing,
                          onUnitChanged: widget.cubit.selectUnitForNew,
                          onSelectionChanged: widget.cubit.syncMatrixSelection,
                          onPreflightSelection:
                              widget.cubit.preflightAndSyncMatrixSelection,
                        ),
                      AppButton(
                        ProductVariantsKeys.dismissMissingCombinations,
                        onPressed: _dismissMissingCombinations,
                        variant: AppButtonVariant.text,
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      );
    },
  );
}
