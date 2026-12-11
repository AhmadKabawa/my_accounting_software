import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_gap.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/base_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/bloc_effect_listener.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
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
  GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  AppKey? _failure;
  Map<String, AppKey> _fieldErrors = const {};

  @override
  void initState() {
    super.initState();
    widget.fields.addListener(_onFieldsChanged);
  }

  @override
  void didUpdateWidget(covariant CrudEditorDialog<C, S, E> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fields != widget.fields) {
      oldWidget.fields.removeListener(_onFieldsChanged);
      widget.fields.addListener(_onFieldsChanged);
    }
  }

  void _onFieldsChanged() {
    if (mounted) setState(() {});
  }

  void _clearFailure() {
    if ((_failure == null && _fieldErrors.isEmpty) || !mounted) return;
    setState(() {
      _failure = null;
      _fieldErrors = const {};
    });
  }

  Future<void> _save() async {
    if (_formKey.currentState?.validate() != true) return;
    await widget.onSave();
  }

  VoidCallback? _clearFields() {
    final snapshot = widget.fields.snapshot();
    widget.fields.clearAll();
    final undoFeature = widget.onClearAll?.call();
    if (widget.onClearAll == null) widget.onReset?.call();
    if (!mounted) return null;
    setState(() {
      _failure = null;
      _fieldErrors = const {};
    });
    return () {
      widget.fields.restoreSnapshot(snapshot);
      undoFeature?.call();
    };
  }

  VoidCallback? _restoreFields() {
    final snapshot = widget.fields.snapshot();
    widget.fields.reset();
    widget.onReset?.call();
    if (!mounted) return null;
    setState(() {
      _failure = null;
      _fieldErrors = const {};
      _formKey = GlobalKey<FormState>();
    });
    return () => widget.fields.restoreSnapshot(snapshot);
  }

  void _reset() {
    widget.fields.reset();
    widget.onReset?.call();
    if (!mounted) return;
    setState(() {
      _failure = null;
      _fieldErrors = const {};
      // Recreate FormFieldState to clear validation messages without
      // overwriting externally owned controllers with empty initial values.
      _formKey = GlobalKey<FormState>();
    });
  }

  @override
  void dispose() {
    widget.fields.removeListener(_onFieldsChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<C, S>(
    bloc: widget.cubit,
    builder: (context, state) {
      final busy = widget.isSaving(state) || widget.extraBusy;
      final scope = CrudEditorScope(
        formKey: _formKey,
        fields: widget.fields,
        busy: busy,
        clearFailure: _clearFailure,
        changed: _onFieldsChanged,
        fieldErrorFor: (field) => _fieldErrors[field],
      );
      return BlocEffectListener<E, C>(
        cubit: widget.cubit,
        onEffect: (context, effect) {
          switch (widget.outcome(effect)) {
            case CrudEditorSuccess(:final result):
              widget.onSuccess?.call(effect);
              Navigator.of(context).pop(result ?? true);
            case CrudEditorFailure(:final messageKey, :final fieldErrors):
              widget.onFailure?.call(effect);
              if (mounted) {
                setState(() {
                  _failure = messageKey;
                  _fieldErrors = fieldErrors;
                });
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _formKey.currentState?.validate();
                });
              }
          }
        },
        child: AppFormDialog(
          titleKey: widget.labels.titleFor(widget.mode),
          subtitleKey: widget.labels.subtitle,
          saveLabelKey: widget.saveLabelBuilder?.call() ?? widget.labels.save,
          cancelLabelKey: widget.labels.cancel,
          isEditing: widget.mode == CrudEditorMode.edit,
          requireDirtyToSave: false,
          onClearAll: widget.mode == CrudEditorMode.add ? _clearFields : null,
          onRestoreOriginal: widget.mode == CrudEditorMode.edit
              ? _restoreFields
              : null,
          onReset: _reset,
          busy: busy,
          saveEnabled: !busy,
          dirty: widget.fields.dirty || widget.extraDirty,
          errorKey: _failure,
          onSave: _save,
          child: Form(
            key: _formKey,
            child: _spacedFields(context, widget.builder(context, scope)),
          ),
        ),
      );
    },
  );

  Widget _spacedFields(BuildContext context, Widget fields) {
    if (fields is! Column) return fields;
    return Column(
      key: fields.key,
      mainAxisAlignment: fields.mainAxisAlignment,
      mainAxisSize: fields.mainAxisSize,
      crossAxisAlignment: fields.crossAxisAlignment,
      textDirection: fields.textDirection,
      verticalDirection: fields.verticalDirection,
      textBaseline: fields.textBaseline,
      spacing: context.ui.spacing.md,
      children: [
        for (final child in fields.children)
          if (child is! Gap || child.expand || child.axis == Axis.horizontal)
            child,
      ],
    );
  }
}
