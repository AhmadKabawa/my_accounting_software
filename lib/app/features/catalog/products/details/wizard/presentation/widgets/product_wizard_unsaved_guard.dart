import 'package:flutter/foundation.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';

class ProductWizardUnsavedGuard {
  final Object _key = Object();
  UnsavedChangesGuard? _guard;
  int _branchIndex = 0;

  void updateScope(UnsavedChangesGuardScope? scope) {
    if (!identical(_guard, scope?.guard)) {
      _guard?.unregister(_key);
      _guard = scope?.guard;
    }
    _branchIndex = scope?.activeBranchIndex ?? 0;
  }

  void updateForm({
    required bool dirty,
    required Future<bool> Function() confirm,
    required VoidCallback discard,
  }) {
    _guard?.updateForm(
      key: _key,
      branchIndex: _branchIndex,
      dirty: dirty,
      confirm: confirm,
      discard: discard,
    );
  }

  void dispose() {
    _guard?.unregister(_key);
    _guard = null;
  }
}
