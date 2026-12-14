import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

/// Shared responsive shell for create/edit forms.
///
/// Dirty forms can be reset to their initial values through a confirmed,
/// mode-specific action supplied by the shared CRUD editor.
///
/// A successful save is closed explicitly by the caller with
/// `Navigator.pop(context, true)`; that programmatic close intentionally
/// bypasses this widget's dirty-form guard.
class AppFormDialog extends StatefulWidget {
  const AppFormDialog({
    super.key,
    required this.titleKey,
    required this.child,
    required this.onSave,
    this.subtitleKey,
    this.saveLabelKey,
    this.cancelLabelKey,
    this.resetLabelKey,
    this.resetMessageKey,
    this.onReset,
    this.onClearAll,
    this.onRestoreOriginal,
    this.isEditing = false,
    this.saveEnabled = true,
    this.busy = false,
    this.dirty = false,
    this.requireDirtyToSave = true,
    this.errorKey,
  });

  final AppKey titleKey;
  final AppKey? subtitleKey;
  final Widget child;
  final AppKey? saveLabelKey;
  final AppKey? cancelLabelKey;
  final AppKey? resetLabelKey;
  final AppKey? resetMessageKey;
  @Deprecated('Use onRestoreOriginal; reset is now an immediate header action.')
  final VoidCallback? onReset;
  final VoidCallback? Function()? onClearAll;
  final VoidCallback? Function()? onRestoreOriginal;
  final bool isEditing;
  final Future<void> Function() onSave;
  final bool saveEnabled;
  final bool busy;
  final bool dirty;

  /// Whether an edit form must change before its save action is enabled.
  final bool requireDirtyToSave;
  final AppKey? errorKey;

  @override
  State<AppFormDialog> createState() => _AppFormDialogState();
}

class _AppFormDialogState extends State<AppFormDialog> {
  static const _headerActionCount = 3;

  final _formFocusScopeKey = GlobalKey();
  bool _autofocusRequested = false;

  Future<void> _requestClose() async {
    if (widget.busy) return;
    if (!widget.dirty) {
      Navigator.of(
        context,
      ).pop(_AppFormDialogResultScope.cancelResultFor(context));
      return;
    }

    final confirmed = await showConfirmDialog(
      context,
      titleKey: TemplateKeys.ignoreChangesQuestion,
      messageKey: TemplateKeys.unsavedChanges,
      severity: ConfirmDialogSeverity.critical,
      confirmLabelKey: TemplateKeys.discardChanges,
      cancelLabelKey: TemplateKeys.continueEditing,
    );
    if (confirmed && mounted && !widget.busy) {
      Navigator.of(
        context,
      ).pop(_AppFormDialogResultScope.cancelResultFor(context));
    }
  }

  void _showUndoMessage(AppKey messageKey, VoidCallback? undo) {
    if (!mounted) return;
    MessageViewWidgets.showMessage(
      context,
      messageKey: messageKey,
      type: MessageType.success,
      actionKey: undo == null ? null : CommonKeys.undo,
      onAction: undo,
    );
  }

  void _clearAll() {
    if (widget.busy || !widget.dirty) return;
    final undo = widget.onClearAll?.call();
    _showUndoMessage(TemplateKeys.fieldsCleared, undo);
  }

  void _restoreOriginal() {
    if (widget.busy || !widget.dirty) return;
    final undo = widget.onRestoreOriginal?.call();
    if (undo == null && widget.onReset != null) {
      widget.onReset!();
    }
    _showUndoMessage(TemplateKeys.valuesRestored, undo);
  }

  Future<void> _save() async {
    if (widget.busy || !widget.saveEnabled) return;
    await widget.onSave();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isEditing && !_autofocusRequested) {
      _autofocusRequested = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final focusContext = _formFocusScopeKey.currentContext;
        if (focusContext != null) FocusScope.of(focusContext).nextFocus();
      });
    }
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): _requestClose,
      },
      child: Focus(
        autofocus: true,
        child: PopScope(
          canPop: !widget.busy && !widget.dirty,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) _requestClose();
          },
          child: _buildSurface(context),
        ),
      ),
    );
  }

  Widget _buildSurface(BuildContext context) {
    final ui = context.ui;
    final isSheet =
        _AppFormDialogResultScope.isSheetFor(context) ?? ui.screen.isMobile;
    final isDialog = !isSheet;
    final content = <Widget>[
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
            actionExtent * _headerActionCount + context.ui.spacing.xs * 2;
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
    final footer = Padding(
      padding: ui.padding.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: ScreenEngine.isMobile(context)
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

/// Opens the shared form shell as a centered dialog or a full-height mobile
/// sheet. The PopScope intercepts back and barrier taps for dirty or busy forms.
///
/// Dragging the sheet down is disabled: a drag ends in `Navigator.pop`, which
/// bypasses PopScope and would discard unsaved input. The sheet is full height
/// and its content scrolls, so a drag gesture would fight the form anyway.
class _AppFormDialogResultScope extends InheritedWidget {
  const _AppFormDialogResultScope({
    required this.cancelResult,
    required this.isSheet,
    required super.child,
  });

  final Object? cancelResult;
  final bool isSheet;

  static Object? cancelResultFor(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_AppFormDialogResultScope>();
    return scope == null ? false : scope.cancelResult;
  }

  static bool? isSheetFor(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_AppFormDialogResultScope>()
      ?.isSheet;

  @override
  bool updateShouldNotify(_AppFormDialogResultScope oldWidget) =>
      cancelResult != oldWidget.cancelResult || isSheet != oldWidget.isSheet;
}

Future<T?> showAppFormDialog<T>(
  BuildContext context,
  WidgetBuilder builder, {
  bool sheetOnTablet = false,
}) {
  final useSheet =
      context.ui.screen.isMobile ||
      (sheetOnTablet && !context.ui.screen.isDesktop);
  if (useSheet) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: true,
      enableDrag: false,
      builder: (sheetContext) => AnimatedPadding(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: _AppFormDialogResultScope(
          cancelResult: T == bool ? false : null,
          isSheet: true,
          child: SizedBox.expand(child: builder(sheetContext)),
        ),
      ),
    );
  }

  return showDialog<T>(
    context: context,
    barrierDismissible: true,
    useSafeArea: true,
    builder: (dialogContext) => Dialog(
      insetPadding: EdgeInsets.all(dialogContext.ui.spacing.lg),
      child: _AppFormDialogResultScope(
        cancelResult: T == bool ? false : null,
        isSheet: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: AppComponentSize.formDialogWidth.of(dialogContext),
            maxHeight:
                MediaQuery.sizeOf(dialogContext).height -
                dialogContext.ui.spacing.lg * 2,
          ),
          child: builder(dialogContext),
        ),
      ),
    ),
  );
}
