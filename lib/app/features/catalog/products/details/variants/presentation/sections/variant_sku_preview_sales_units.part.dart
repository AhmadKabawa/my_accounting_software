part of 'variant_sku_preview.dart';

extension _VariantsContentSalesUnits on _VariantsContentState {
  Widget _buildWithSalesUnitsQuery(BuildContext context) {
    final controller = widget.scope.salesUnitsViewController;
    if (controller == null) {
      return _buildForQuery(context, const SalesUnitsQuery());
    }
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => _buildForQuery(
        context,
        controller.state.query,
      ),
    );
  }

  Widget _buildForQuery(
    BuildContext context,
    SalesUnitsQuery query,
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
          Builder(
            builder: (context) {
              final combinationSummary = VariantCombinationCalculator.calculate(
                colors: state.colors,
                sizes: state.sizes,
                rows: state.rows,
              );
              if (_dismissMissingCombinationsForSession) {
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
                    type: AppTextType.bodySmall,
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
                          requiresVariantOptionValues: state.requiresVariantOptionValues,
                          actionLabelKey: ProductVariantsKeys.reviewAndGenerateMissing,
                          onUnitChanged: widget.cubit.selectUnitForNew,
                          onSelectionChanged: widget.cubit.syncMatrixSelection,
                          onPreflightSelection: widget.cubit.preflightAndSyncMatrixSelection,
                        )
                      else
                        Tooltip(
                          message: state.requiresVariantOptionValues
                              ? ProductVariantsKeys.requiredOptionValuesUnsupported
                                  .tr(context: context)
                              : SalesUnitsKeys.matrixUnavailable
                                  .tr(context: context),
                          child: AppButton(
                            ProductVariantsKeys.reviewAndGenerateMissing,
                            onPressed: null,
                            variant: AppButtonVariant.secondary,
                          ),
                        ),
                      AppButton(
                        ProductVariantsKeys.dismissMissingCombinations,
                        onPressed: () => setState(
                          () => _dismissMissingCombinationsForSession = true,
                        ),
                        variant: AppButtonVariant.text,
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          _buildVariantTable(context, state, rows, canManage),
        ],
      );
    },
  );
}
