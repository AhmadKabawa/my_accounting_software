part of 'variant_sku_preview.dart';

import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_side_panel_host.dart';

extension _VariantsContentEditor on _VariantsContentState {
  Widget _rowEditorContent(String rowKey, bool canManage) =>
      BlocBuilder<VariantsSectionCubit, VariantsSectionState>(
        bloc: widget.cubit,
        builder: (context, latestState) {
          final matches = latestState.rows.where(
            (row) => row.key == rowKey,
          );
          if (matches.isEmpty) {
            return const AppText(ProductVariantsKeys.variantNotFound);
          }
          return VariantRowCard(
            key: ValueKey('edit-' + rowKey),
            row: matches.first,
            state: latestState,
            cubit: widget.cubit,
            readOnly: !canManage,
          );
        },
      );

  Future<void> _openRowEditor(
    BuildContext context,
    String rowKey,
    bool canManage,
  ) async {
    final snapshot = List<VariantDraft>.unmodifiable(widget.cubit.state.rows);
    widget.scope.salesUnitsViewController?.openVariantDetails(rowKey);
    if (context.ui.screen.isDesktop) {
      widget.scope.desktopSidePanelMode.value = SalesUnitsSidePanelMode.rowEdit;
      widget.scope.desktopSidePanel.value = (panelContext) => AppDetailsPanel(
        titleKey: ProductVariantsKeys.editVariant,
        closeLabelKey: ProductVariantsKeys.closeEditor,
        onClose: () => unawaited(
          _closeDesktopEditor(panelContext, snapshot),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: _rowEditorContent(rowKey, canManage),
              ),
            ),
            SizedBox(height: panelContext.ui.spacing.md),
            AppButton(
              ProductVariantsKeys.doneEditing,
              onPressed: () {
                widget.scope.salesUnitsViewController?.closeVariantDetails();
                widget.scope.desktopSidePanel.value = null;
              },
            ),
          ],
        ),
      );
      return;
    }

    while (context.mounted) {
      final result = await showAppFormDialog<bool>(
        context,
        (dialogContext) => AppFormDialog(
          titleKey: ProductVariantsKeys.editVariant,
          saveLabelKey: ProductVariantsKeys.doneEditing,
          cancelLabelKey: ProductVariantsKeys.closeEditor,
          isEditing: false,
          dirty: false,
          onSave: () async => Navigator.of(dialogContext).pop(true),
          child: _rowEditorContent(rowKey, canManage),
        ),
        sheetOnTablet: true,
      );
      if (!context.mounted) return;
      if (result == true) {
        widget.scope.salesUnitsViewController?.closeVariantDetails();
        return;
      }
      if (!widget.cubit.hasChangesSince(snapshot)) {
        widget.scope.salesUnitsViewController?.closeVariantDetails();
        return;
      }
      final discard = await _confirmDiscard(context);
      if (!context.mounted) return;
      if (discard) {
        widget.cubit.discardChangesSince(snapshot);
        widget.scope.salesUnitsViewController?.closeVariantDetails();
        return;
      }
    }
  }

  Future<void> _closeDesktopEditor(
    BuildContext context,
    List<VariantDraft> snapshot,
  ) async {
    if (widget.cubit.hasChangesSince(snapshot)) {
      final discard = await _confirmDiscard(context);
      if (!context.mounted || !discard) return;
      widget.cubit.discardChangesSince(snapshot);
    }
    widget.scope.salesUnitsViewController?.closeVariantDetails();
    widget.scope.desktopSidePanel.value = null;
  }

  Future<bool> _confirmDiscard(BuildContext context) =>
      showConfirmDialog(
        context,
        titleKey: ProductVariantsKeys.unsavedEditsTitle,
        messageKey: ProductVariantsKeys.unsavedEditsMessage,
        severity: ConfirmDialogSeverity.warning,
        confirmLabelKey: ProductVariantsKeys.discardEdits,
        cancelLabelKey: ProductVariantsKeys.keepEditing,
      );
}
