part of 'print_template_editor_screen.dart';

extension _PrintTemplateEditorPage on _PrintTemplateEditorScreenState {
  Widget _buildPage(BuildContext context) {
    final access = context.watch<AccessCubit>();
    final hasPermission =
        access.state.isReady && access.can(Permissions.printTemplates.manage);
    final allowed = hasPermission && widget.cubit.canManage;
    final validation = _validationError();
    final assetKeys = _assetKeys;
    final canEdit =
        allowed && !_readOnly && !_saving && !_loading && !_uploading;
    final upload = canEdit && _canUpload ? _uploadAsset : null;
    return Scaffold(
      body: SafeArea(
        child: FormPageTemplate(
          titleKey: PrintTemplateEditorKeys.editor,
          contentWidth: AppComponentSize.detailContentWidth,
          state: _loading
              ? AppPageState.loading
              : _error != null && _history == null
              ? AppPageState.error
              : AppPageState.content,
          errorKey: _error ?? PrintTemplateEditorKeys.editorLoadFailed,
          dirty: _dirty,
          saving: _saving || _uploading,
          saveEnabled: canEdit && _dirty && validation == null,
          onSave: _save,
          onCancel: () => context.pop(false),
          onDiscard: () {
            if (_history == null) return;
            _editPage(() {
              _history = PrintTemplateEditorHistory(_initialTemplate!);
            });
          },
          child: _history == null
              ? Column(
                  children: [
                    AppButton(PrintTemplateKeys.reload, onPressed: _load),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppButtonGroup(
                      buttons: [
                        AppButton(
                          PrintTemplateTransferKeys.exportJson,
                          variant: AppButtonVariant.outlined,
                          onPressed: _exporting
                              ? null
                              : () => _export(file: false),
                        ),
                        AppButton(
                          PrintTemplateTransferKeys.saveFile,
                          variant: AppButtonVariant.outlined,
                          isLoading: _exporting,
                          onPressed: _exporting
                              ? null
                              : () => _export(file: true),
                        ),
                      ],
                    ),
                    PrintTemplateEditorToolbar(
                      dirty: _dirty,
                      canUndo: _history!.canUndo,
                      canRedo: _history!.canRedo,
                      enabled: canEdit,
                      onUndo: _undo,
                      onRedo: _redo,
                    ),
                    if (_readOnly)
                      AppCard(
                        child: AppText(PrintTemplateEditorKeys.builtInReadOnly),
                      ),
                    if (!hasPermission)
                      AppCard(child: AppText(ErrorKeys.permission))
                    else if (!widget.cubit.canManage)
                      AppCard(
                        child: AppText(PrintTemplateKeys.remoteUnavailable),
                      ),
                    if (_error != null && _history != null)
                      AppCard(child: AppText(_error!)),
                    if (validation != null &&
                        _dirty &&
                        _template.name.trim().isNotEmpty)
                      AppCard(
                        child: AppText(PrintTemplateEditorKeys.invalidTemplate),
                      ),
                    context.ui.spacing.gap(AppSpacing.md),
                    PrintTemplateEditorWorkspace(
                      template: _template,
                      assetKeys: assetKeys,
                      onUpload: upload,
                      selectedIndex: _selectedIndex,
                      enabled: canEdit,
                      renderer: sl<PrintTemplateRenderer>(),
                      onSelect: (index) =>
                          _editPage(() => _selectedIndex = index),
                      onAdd: _add,
                      onMove: _move,
                      onDuplicate: _duplicate,
                      onRemove: _remove,
                      onChangeElement: _changeElement,
                    ),
                    context.ui.spacing.gap(AppSpacing.md),
                    PrintTemplateSettingsPanel(
                      template: _template,
                      enabled: canEdit,
                      assetKeys: assetKeys,
                      onUpload: upload,
                      onChanged: _change,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
