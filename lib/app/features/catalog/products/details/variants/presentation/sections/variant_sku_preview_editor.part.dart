part of 'variant_sku_preview.dart';

extension _VariantsContentEditor on _VariantsContentState {
  Widget _rowEditorContent(String rowKey, bool canManage) =>
      BlocBuilder<VariantsSectionCubit, VariantsSectionState>(
        bloc: widget.cubit,
        builder: (context, latestState) {
          final matches = latestState.rows.where((row) => row.key == rowKey);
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

  void _openRowEditor(BuildContext context, String rowKey, bool canManage) {
    final snapshot = List<VariantDraft>.unmodifiable(widget.cubit.state.rows);
    widget.scope.salesUnitsViewController?.openVariantDetails(rowKey);
    widget.scope.desktopSidePanelMode.value = SalesUnitsSidePanelMode.rowEdit;
    var confirmClose = false;

    widget.scope.desktopSidePanel.value = (panelContext) {
      void finish({bool discard = false}) {
        if (discard) widget.cubit.discardChangesSince(snapshot);
        widget.scope.salesUnitsViewController?.closeVariantDetails();
        widget.scope.desktopSidePanel.value = null;
        if (ModalRoute.of(panelContext) is PopupRoute) {
          Navigator.of(panelContext).pop();
        }
      }

      return StatefulBuilder(
        builder: (panelContext, setPanelState) {
          void requestClose() {
            if (confirmClose) {
              setPanelState(() => confirmClose = false);
            } else if (widget.cubit.hasChangesSince(snapshot)) {
              setPanelState(() => confirmClose = true);
            } else {
              finish();
            }
          }

          final panel = AppDetailsPanel(
            titleKey: confirmClose
                ? ProductVariantsKeys.unsavedEditsTitle
                : ProductVariantsKeys.editVariant,
            closeLabelKey: ProductVariantsKeys.closeEditor,
            onClose: requestClose,
            child: confirmClose
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AppText(ProductVariantsKeys.unsavedEditsMessage),
                      SizedBox(height: panelContext.ui.spacing.sm),
                      Wrap(
                        spacing: panelContext.ui.spacing.sm,
                        children: [
                          AppButton(
                            ProductVariantsKeys.keepEditing,
                            variant: AppButtonVariant.outlined,
                            onPressed: () =>
                                setPanelState(() => confirmClose = false),
                          ),
                          AppButton(
                            ProductVariantsKeys.discardEdits,
                            onPressed: () => finish(discard: true),
                          ),
                        ],
                      ),
                    ],
                  )
                : SingleChildScrollView(
                    primary: false,
                    child: _rowEditorContent(rowKey, canManage),
                  ),
            flexibleBody: true,
            footer: confirmClose
                ? null
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AppText(SalesUnitsKeys.draftSaveNotice),
                      context.ui.spacing.gap(AppSpacing.sm),
                      AppButton(
                        ProductVariantsKeys.doneEditing,
                        size: AppButtonSize.small,
                        onPressed: () => finish(),
                      ),
                    ],
                  ),
          );
          return panel;
        },
      );
    };
  }
}
