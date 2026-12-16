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
          // D1: keep the matrix action visible but unavailable.
          if (widget.scope.salesUnitsViewController == null)
            AppButton(
              ProductVariantsKeys.generateVariants,
              onPressed: null,
              variant: AppButtonVariant.secondary,
            ),
          _buildVariantTable(context, state, rows, canManage),
        ],
      );
    },
  );
}
