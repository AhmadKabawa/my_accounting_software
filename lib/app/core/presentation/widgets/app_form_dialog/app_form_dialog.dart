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

import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_action_bar.dart';

part 'app_form_dialog_surface.part.dart';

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
    this.embedded = false,
    this.useFormActionBar = false,
    this.footerSummary,
    this.secondaryLabelKey,
    this.onSecondary,
    this.secondaryEnabled = true,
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
  final bool embedded;

  /// New generic editors use the shared action policy; legacy dialogs opt out.
  final bool useFormActionBar;
  final Widget? footerSummary;
  final AppKey? secondaryLabelKey;
  final VoidCallback? onSecondary;
  final bool secondaryEnabled;

  @override
  State<AppFormDialog> createState() => _AppFormDialogState();
}

class _AppFormDialogState extends State<AppFormDialog> {
  static const _headerActionCount = 3;

  final _formFocusScopeKey = GlobalKey();
  bool _autofocusRequested = false;
  bool _confirmDiscard = false;

  Future<void> _requestClose() async {
    if (widget.busy) return;
    if (!widget.dirty) {
      Navigator.of(
        context,
      ).pop(_AppFormDialogResultScope.cancelResultFor(context));
      return;
    }

    if (widget.embedded) {
      setState(() => _confirmDiscard = true);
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

  void _cancelDiscard() => setState(() => _confirmDiscard = false);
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
  AppComponentSize dialogWidth = AppComponentSize.formDialogWidth,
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
            maxWidth: dialogWidth.of(dialogContext),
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

/// A wide operation dialog with the shared full-height phone sheet and guard.
Future<T?> showTransactionDialog<T>(
  BuildContext context,
  WidgetBuilder builder,
) => showAppFormDialog<T>(
  context,
  builder,
  dialogWidth: AppComponentSize.transactionDialogWidth,
);
