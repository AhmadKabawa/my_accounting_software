import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';

enum EntityEditorPresentation { dialog, page }

sealed class EntityEditorOutcome {
  const EntityEditorOutcome();
}

final class EntityEditorSuccess extends EntityEditorOutcome {
  const EntityEditorSuccess([this.result]);

  final Object? result;
}

final class EntityEditorFailure extends EntityEditorOutcome {
  const EntityEditorFailure(this.messageKey, {this.fieldErrors = const {}});

  final AppKey messageKey;
  final Map<String, AppKey> fieldErrors;
}

class EntityEditorScope {
  const EntityEditorScope({
    required this.formKey,
    required this.busy,
    required this.clearFailure,
    required this.changed,
    required this.fieldErrorFor,
  });

  final GlobalKey<FormState> formKey;
  final bool busy;
  final VoidCallback clearFailure;
  final VoidCallback changed;
  final AppKey? Function(String field) fieldErrorFor;
}

/// Secondary submission in a dialog footer, for example saving a draft.
class EntityEditorSecondaryAction {
  const EntityEditorSecondaryAction({
    required this.labelKey,
    required this.submit,
    this.enabled = true,
  });

  final AppKey labelKey;
  final Future<EntityEditorOutcome?> Function() submit;
  final bool enabled;
}

/// Feature-independent editor contract. The caller owns its draft, data
/// loading, authorization and persistence; Core owns the form lifecycle.
class EntityEditorConfig {
  const EntityEditorConfig({
    required this.titleKey,
    required this.builder,
    required this.onSave,
    required this.isDirty,
    this.subtitleKey,
    this.secondaryAction,
    this.footerSummary,
    this.saveLabelKey = CommonKeys.save,
    this.cancelLabelKey = CommonKeys.cancel,
    this.saveLabelBuilder,
    this.presentation = EntityEditorPresentation.dialog,
    this.onSuccess,
    this.onPageCancel,
    this.state = AppPageState.content,
    this.loadError,
    this.onRetry,
    this.changes,
    this.saving = false,
    this.canSave = true,
    this.isEditing = false,
    this.requireDirtyToSave = false,
    this.onClearAll,
    this.onRestoreOriginal,
    this.onReset,
    this.legacyColumnSpacing = false,
  });

  final AppKey titleKey;
  final AppKey? subtitleKey;
  final EntityEditorSecondaryAction? secondaryAction;
  final Widget? footerSummary;
  final AppKey saveLabelKey;
  final AppKey cancelLabelKey;
  final AppKey Function()? saveLabelBuilder;
  final EntityEditorPresentation presentation;

  /// Optional continuation after durable save (for example a dependent step).
  final ValueChanged<Object?>? onSuccess;

  /// Optional page destination after the shared dirty confirmation.
  final VoidCallback? onPageCancel;
  final AppPageState state;
  final AppKey? loadError;
  final VoidCallback? onRetry;
  final Listenable? changes;
  final bool Function() isDirty;
  final bool saving;
  final bool canSave;
  final bool isEditing;
  final bool requireDirtyToSave;
  final Widget Function(BuildContext, EntityEditorScope) builder;

  /// A null result delegates completion to an external effect adapter.
  final Future<EntityEditorOutcome?> Function() onSave;
  final VoidCallback? Function()? onClearAll;
  final VoidCallback? Function()? onRestoreOriginal;
  final VoidCallback? onReset;

  /// Preserve the historical CRUD dialog's exact Column spacing.
  final bool legacyColumnSpacing;
}
