part of 'app_form_dialog.dart';

extension _AppFormDialogSurface on _AppFormDialogState {
  Widget _buildSurface(BuildContext context) {
    final ui = context.ui;
    final isSheet =
        _AppFormDialogResultScope.isSheetFor(context) ?? ui.screen.isMobile;
    final isDialog = !isSheet && !widget.embedded;
    final content = <Widget>[
      if (_confirmDiscard) ...[
        const InlineBanner(
          messageKey: TemplateKeys.unsavedChanges,
          variant: InlineBannerVariant.warning,
        ),
        Wrap(
          spacing: ui.spacing.sm,
          children: [
            AppButton(
              TemplateKeys.discardChanges,
              onPressed: widget.busy ? null : () => Navigator.of(context).pop(),
            ),
            AppButton(
              TemplateKeys.continueEditing,
              variant: AppButtonVariant.outlined,
              onPressed: _cancelDiscard,
            ),
          ],
        ),
      ],
      if (widget.errorKey != null) ...[
        InlineBanner(
          messageKey: widget.errorKey!,
          variant: InlineBannerVariant.error,
        ),
        ui.spacing.gap(AppSpacing.md),
      ],
      FocusScope(
        child: Builder(key: _formFocusScopeKey, builder: (_) => widget.child),
      ),
    ];
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(
          widget.titleKey,
          type: AppTextType.titleLarge,
          maxLines: 2,
          useEllipsis: true,
        ),
        if (widget.subtitleKey != null) ...[
          ui.spacing.gap(AppSpacing.xs),
          AppText(
            widget.subtitleKey!,
            type: AppTextType.bodySmall,
            maxLines: 2,
            useEllipsis: true,
          ),
        ],
      ],
    );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIconButton(
          AppIcons.deleteSweep,
          tooltipKey: TemplateKeys.clearAllFields,
          color: ui.theme.colors.error,
          onPressed: !widget.busy && widget.dirty && widget.onClearAll != null
              ? _clearAll
              : null,
        ),
        ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
        AppIconButton(
          AppIcons.restartAlt,
          tooltipKey: TemplateKeys.restoreOriginalValues,
          onPressed:
              !widget.busy &&
                  widget.dirty &&
                  (widget.onRestoreOriginal != null || widget.onReset != null)
              ? _restoreOriginal
              : null,
        ),
        ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
        AppIconButton(
          AppIcons.close,
          tooltipKey: TemplateKeys.closeForm,
          onPressed: widget.busy ? null : _requestClose,
        ),
      ],
    );
    final mobileHeader = LayoutBuilder(
      builder: (context, constraints) {
        // Header constraints already account for horizontal padding. Keep
        // the touch-target estimate fixed so it cannot shrink along with a
        // narrow viewport and incorrectly select the inline layout.
        final actionExtent = context.ui.size.width(
          AppComponentSize.large,
          mode: ResponsiveMode.fixed,
        );
        final actionsWidth =
            actionExtent * _AppFormDialogState._headerActionCount +
            context.ui.spacing.xs * 2;
        const minimumTitleWidth = 120.0;
        final availableWidth = constraints.maxWidth;
        if (availableWidth.isFinite &&
            availableWidth >= actionsWidth + minimumTitleWidth) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: AppText(
                      widget.titleKey,
                      type: AppTextType.titleLarge,
                      maxLines: 1,
                      useEllipsis: true,
                    ),
                  ),
                  actions,
                ],
              ),
              if (widget.subtitleKey != null) ...[
                ui.spacing.gap(AppSpacing.xs),
                AppText(
                  widget.subtitleKey!,
                  type: AppTextType.bodySmall,
                  maxLines: 2,
                  useEllipsis: true,
                ),
              ],
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            title,
            ui.spacing.gap(AppSpacing.sm),
            Align(alignment: AlignmentDirectional.centerEnd, child: actions),
          ],
        );
      },
    );
    final header = Padding(
      padding: ui.padding.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: ScreenEngine.isMobile(context)
          ? mobileHeader
          : Row(
              children: [
                Expanded(child: title),
                actions,
              ],
            ),
    );
    final cancelButton = AppButton(
      widget.cancelLabelKey ?? CommonKeys.cancel,
      variant: AppButtonVariant.outlined,
      onPressed: widget.busy ? null : _requestClose,
    );
    final saveButton = AppButton(
      widget.saveLabelKey ?? CommonKeys.save,
      isLoading: widget.busy,
      onPressed:
          widget.busy ||
              !widget.saveEnabled ||
              (widget.isEditing && widget.requireDirtyToSave && !widget.dirty)
          ? null
          : _save,
    );
    final footerActions = Padding(
      padding: ui.padding.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: widget.useFormActionBar || widget.onSecondary != null
          ? FormActionBar(
              onCancel: widget.onSecondary ?? _requestClose,
              cancelEnabled:
                  widget.onSecondary == null || widget.secondaryEnabled,
              onSave: _save,
              cancelLabelKey:
                  widget.secondaryLabelKey ??
                  widget.cancelLabelKey ??
                  CommonKeys.cancel,
              saveLabelKey: widget.saveLabelKey ?? CommonKeys.save,
              saving: widget.busy,
              saveEnabled:
                  widget.saveEnabled &&
                  (!widget.isEditing ||
                      !widget.requireDirtyToSave ||
                      widget.dirty),
            )
          : ScreenEngine.isMobile(context)
          ? Row(
              children: [
                Expanded(child: cancelButton),
                ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
                Expanded(child: saveButton),
              ],
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(child: cancelButton),
                ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
                Flexible(child: saveButton),
              ],
            ),
    );
    final summary = widget.footerSummary;
    final footer = summary == null
        ? footerActions
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: ui.padding.symmetric(horizontal: AppSpacing.lg),
                child: summary,
              ),
              footerActions,
            ],
          );
    if (isDialog) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          Divider(
            height: AppBorderWidth.thin.of(context),
            thickness: AppBorderWidth.thin.of(context),
            color: ui.theme.colors.outlineVariant,
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: ui.padding.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: content,
              ),
            ),
          ),
          Divider(
            height: AppBorderWidth.thin.of(context),
            thickness: AppBorderWidth.thin.of(context),
            color: ui.theme.colors.outlineVariant,
          ),
          footer,
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        Divider(
          height: AppBorderWidth.thin.of(context),
          thickness: AppBorderWidth.thin.of(context),
          color: ui.theme.colors.outlineVariant,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: ui.padding.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: content,
            ),
          ),
        ),
        Divider(
          height: AppBorderWidth.thin.of(context),
          thickness: AppBorderWidth.thin.of(context),
          color: ui.theme.colors.outlineVariant,
        ),
        footer,
      ],
    );
  }
}
