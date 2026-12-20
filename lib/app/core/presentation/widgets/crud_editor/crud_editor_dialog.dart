import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/base_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/bloc_effect_listener.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor_fields.dart';

enum CrudEditorMode { add, edit, duplicate }

class CrudEditorLabels {
  const CrudEditorLabels({
    required this.addTitle,
    required this.editTitle,
    required this.duplicateTitle,
    required this.subtitle,
    required this.save,
    required this.cancel,
  });

  final AppKey addTitle;
  final AppKey editTitle;
  final AppKey duplicateTitle;
  final AppKey subtitle;
  final AppKey save;
  final AppKey cancel;

  AppKey titleFor(CrudEditorMode mode) => switch (mode) {
    CrudEditorMode.add => addTitle,
    CrudEditorMode.edit => editTitle,
    CrudEditorMode.duplicate => duplicateTitle,
  };
}

sealed class CrudEditorOutcome {
  const CrudEditorOutcome();
}

final class CrudEditorSuccess extends CrudEditorOutcome {
  const CrudEditorSuccess([this.result]);

  /// Value returned by the editor after a successful save.
  /// Existing editors omit it and retain the historical `true` result.
  final Object? result;
}

final class CrudEditorFailure extends CrudEditorOutcome {
  const CrudEditorFailure(this.messageKey, {this.fieldErrors = const {}});

  final AppKey messageKey;
  final Map<String, AppKey> fieldErrors;
}

class CrudEditorScope {
  const CrudEditorScope({
    required this.formKey,
    required this.fields,
    required this.busy,
    required this.clearFailure,
    required this.changed,
    required this.fieldErrorFor,
  });

  final GlobalKey<FormState> formKey;
  final CrudEditorFields fields;
  final bool busy;
  final VoidCallback clearFailure;
  final VoidCallback changed;
  final AppKey? Function(String field) fieldErrorFor;
}

/// Shared lifecycle and form shell for feature-specific CRUD editor fields.
///
/// The caller owns [fields] and must dispose it with its editor state.
class CrudEditorDialog<C extends BaseCubit<S, E>, S, E> extends StatefulWidget {
  const CrudEditorDialog({
    super.key,
    required this.cubit,
    required this.fields,
    required this.mode,
    required this.labels,
    required this.isSaving,
    required this.outcome,
    required this.onSave,
    required this.builder,
    this.extraBusy = false,
    this.extraDirty = false,
    this.onReset,
    this.onClearAll,
    this.onSuccess,
    this.onFailure,
    this.saveLabelBuilder,
  });

  final C cubit;
  final CrudEditorFields fields;
  final CrudEditorMode mode;
  final CrudEditorLabels labels;
  final bool Function(S state) isSaving;
  final CrudEditorOutcome Function(E effect) outcome;
  final Future<void> Function() onSave;
  final Widget Function(BuildContext context, CrudEditorScope scope) builder;
  final bool extraBusy;
  final bool extraDirty;

  /// Restores feature-owned values that are not held by [CrudEditorFields].
  final VoidCallback? onReset;
  final VoidCallback? Function()? onClearAll;
  final ValueChanged<E>? onSuccess;
  final ValueChanged<E>? onFailure;
  final AppKey Function()? saveLabelBuilder;

  @override
  State<CrudEditorDialog<C, S, E>> createState() =>
      _CrudEditorDialogState<C, S, E>();
}

class _CrudEditorDialogState<C extends BaseCubit<S, E>, S, E>
    extends State<CrudEditorDialog<C, S, E>> {
  final _editorKey = GlobalKey<EntityEditorState>();

  VoidCallback? _clearFields() {
    final snapshot = widget.fields.snapshot();
    widget.fields.clearAll();
    final undoFeature = widget.onClearAll?.call();
    if (widget.onClearAll == null) widget.onReset?.call();
    return () {
      widget.fields.restoreSnapshot(snapshot);
      undoFeature?.call();
    };
  }

  VoidCallback? _restoreFields() {
    final snapshot = widget.fields.snapshot();
    _reset();
    return () => widget.fields.restoreSnapshot(snapshot);
  }

  void _reset() {
    widget.fields.reset();
    widget.onReset?.call();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<C, S>(
    bloc: widget.cubit,
    builder: (context, state) => BlocEffectListener<E, C>(
      cubit: widget.cubit,
      onEffect: (context, effect) {
        final outcome = widget.outcome(effect);
        switch (outcome) {
          case CrudEditorSuccess(:final result):
            widget.onSuccess?.call(effect);
            _editorKey.currentState?.handleOutcome(
              EntityEditorSuccess(result),
            );
          case CrudEditorFailure(:final messageKey, :final fieldErrors):
            widget.onFailure?.call(effect);
            _editorKey.currentState?.handleOutcome(
              EntityEditorFailure(messageKey, fieldErrors: fieldErrors),
            );
        }
      },
      child: EntityEditor(
        key: _editorKey,
        config: EntityEditorConfig(
          titleKey: widget.labels.titleFor(widget.mode),
          subtitleKey: widget.labels.subtitle,
          saveLabelKey: widget.labels.save,
          saveLabelBuilder: widget.saveLabelBuilder,
          cancelLabelKey: widget.labels.cancel,
          isEditing: widget.mode == CrudEditorMode.edit,
          changes: widget.fields,
          saving: widget.isSaving(state) || widget.extraBusy,
          isDirty: () => widget.fields.dirty || widget.extraDirty,
          legacyColumnSpacing: true,
          onClearAll: widget.mode == CrudEditorMode.add ? _clearFields : null,
          onRestoreOriginal: widget.mode == CrudEditorMode.edit
              ? _restoreFields
              : null,
          onReset: _reset,
          onSave: () async {
            await widget.onSave();
            return null;
          },
          builder: (context, scope) => widget.builder(
            context,
            CrudEditorScope(
              formKey: scope.formKey,
              fields: widget.fields,
              busy: scope.busy,
              clearFailure: scope.clearFailure,
              changed: scope.changed,
              fieldErrorFor: scope.fieldErrorFor,
            ),
          ),
        ),
      ),
    ),
  );
}
