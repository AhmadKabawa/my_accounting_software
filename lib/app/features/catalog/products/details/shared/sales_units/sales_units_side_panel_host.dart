import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_host.dart';

enum SalesUnitsSidePanelMode { preview, rowEdit, bulkEdit, tasks, add }

/// Shared responsive host for preview, row edit and bulk edit panel slots.
class SalesUnitsSidePanelHost extends StatelessWidget {
  const SalesUnitsSidePanelHost({
    super.key,
    required this.content,
    this.mode,
    this.previewSlot,
    this.rowEditSlot,
    this.bulkEditSlot,
  });

  final Widget content;
  final SalesUnitsSidePanelMode? mode;
  final Widget? previewSlot;
  final Widget? rowEditSlot;
  final Widget? bulkEditSlot;

  Widget? get activeSlot => switch (mode) {
    SalesUnitsSidePanelMode.preview => previewSlot,
    SalesUnitsSidePanelMode.rowEdit => rowEditSlot,
    SalesUnitsSidePanelMode.bulkEdit ||
    SalesUnitsSidePanelMode.tasks ||
    SalesUnitsSidePanelMode.add => bulkEditSlot,
    null => null,
  };

  @override
  Widget build(BuildContext context) =>
      WorkPanelHost(content: content, panel: activeSlot);

  static Future<T?> showMobileSheet<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    bool isScrollControlled = true,
    bool confirmDismiss = true,
  }) => WorkPanelHost.showSheet<T>(
    context,
    builder: (context) => confirmDismiss
        ? _GuardedSheet<T>(child: builder(context))
        : builder(context),
    isScrollControlled: isScrollControlled,
    allowDismiss: true,
    allowDrag: !confirmDismiss,
  );
}

/// Local form dirty state is not exposed by every legacy panel. On a
/// user-initiated barrier/back dismissal, confirm conservatively. Explicit
/// close/save actions keep their existing lifecycle.
class _GuardedSheet<T> extends StatefulWidget {
  const _GuardedSheet({required this.child});
  final Widget child;

  @override
  State<_GuardedSheet<T>> createState() => _GuardedSheetState<T>();
}

class _GuardedSheetState<T> extends State<_GuardedSheet<T>> {
  bool _confirming = false;

  Future<void> _confirm(T? result) async {
    if (_confirming) return;
    _confirming = true;
    try {
      final accepted = await showConfirmDialog(
        context,
        titleKey: TemplateKeys.ignoreChangesQuestion,
        messageKey: TemplateKeys.unsavedChanges,
        severity: ConfirmDialogSeverity.warning,
        confirmLabelKey: TemplateKeys.discardChanges,
        cancelLabelKey: TemplateKeys.continueEditing,
      );
      if (accepted && mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop(result);
      }
    } finally {
      _confirming = false;
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<T>(
    canPop: false,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) _confirm(result);
    },
    child: widget.child,
  );
}
