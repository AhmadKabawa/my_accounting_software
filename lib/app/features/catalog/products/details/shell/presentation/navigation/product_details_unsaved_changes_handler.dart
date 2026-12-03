import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';

class ProductDetailsUnsavedChangesHandler {
  ProductDetailsUnsavedChangesHandler({
    required this.context,
    required this.hasUnsavedChanges,
    required this.discard,
  });

  final BuildContext Function() context;
  final bool Function() hasUnsavedChanges;
  final VoidCallback discard;
  bool _confirming = false;

  Future<bool> confirmLeave() async {
    if (!hasUnsavedChanges()) return true;
    final pageContext = context();
    if (_confirming || !pageContext.mounted) return false;
    _confirming = true;
    try {
      return await showConfirmDialog(
        pageContext,
        titleKey: ProductDetailsShellKeys.pageTitle,
        messageKey: ProductDetailsShellKeys.leaveWithUnsavedChanges,
        severity: ConfirmDialogSeverity.warning,
        confirmLabelKey: ProductDetailsShellKeys.discardAndLeave,
      );
    } finally {
      _confirming = false;
    }
  }

  void discardForGuard() {
    if (hasUnsavedChanges()) discard();
  }
}
