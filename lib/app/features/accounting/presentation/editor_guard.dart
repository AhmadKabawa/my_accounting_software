import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:flutter/material.dart';

/// AppFormDialog protects local dismissals. Register dirty modal editors with
/// the shell guard too (for guarded global transitions such as logout).
class AccountingEditorGuard {
  AccountingEditorGuard(this.scope);
  final UnsavedChangesGuardScope? scope;
  bool busy = false;

  void sync(BuildContext context, bool dirty) {
    final registration = scope;
    if (registration == null) return;
    registration.guard.updateForm(
      key: this,
      branchIndex: registration.activeBranchIndex,
      dirty: dirty || busy,
      confirm: () async {
        if (busy || !context.mounted) return false;
        return showConfirmDialog(
          context,
          titleKey: TemplateKeys.ignoreChangesQuestion,
          messageKey: TemplateKeys.unsavedChanges,
          severity: ConfirmDialogSeverity.warning,
          confirmLabelKey: TemplateKeys.discardChanges,
          cancelLabelKey: TemplateKeys.continueEditing,
        );
      },
      discard: () {
        if (!context.mounted || busy) return;
        final route = ModalRoute.of(context);
        if (route != null && route.isActive) route.navigator?.removeRoute(route);
      },
    );
  }

  void unregister() => scope?.guard.unregister(this);
}
