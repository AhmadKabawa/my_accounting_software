part of 'variant_sku_preview.dart';

extension _VariantsContentEditor on _VariantsContentState {
  Future<void> _openRowEditor(
    BuildContext context,
    String rowKey,
    bool canManage,
  ) async {
    await showAppFormDialog<bool>(
      context,
      (dialogContext) => AppFormDialog(
        titleKey: ProductVariantsKeys.editVariant,
        saveLabelKey: ProductVariantsKeys.doneEditing,
        cancelLabelKey: ProductVariantsKeys.closeEditor,
        isEditing: false,
        dirty: false,
        onSave: () async => Navigator.of(dialogContext).pop(true),
        child: BlocBuilder<VariantsSectionCubit, VariantsSectionState>(
          bloc: widget.cubit,
          builder: (context, latestState) {
            final matches = latestState.rows.where(
              (row) => row.key == rowKey,
            );
            if (matches.isEmpty) {
              return const AppText(ProductVariantsKeys.variantNotFound);
            }
            final row = matches.first;
            return VariantRowCard(
              key: ValueKey('edit-' + row.key),
              row: row,
              state: latestState,
              cubit: widget.cubit,
              readOnly: !canManage,
            );
          },
        ),
      ),
    );
  }
}
