import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_gap.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';

import 'entity_editor_config.dart';

export 'entity_editor_config.dart';

/// A single lifecycle for dialog and page editors, independent of a Cubit.
class EntityEditor extends StatefulWidget {
  const EntityEditor({super.key, required this.config});

  final EntityEditorConfig config;

  @override
  EntityEditorState createState() => EntityEditorState();
}

class EntityEditorState extends State<EntityEditor> {
  GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  AppKey? _failure;
  Map<String, AppKey> _fieldErrors = const {};
  bool _saving = false;
  bool _finished = false;

  EntityEditorConfig get _config => widget.config;
  bool get _busy => _saving || _config.saving;
  bool get _enabled =>
      !_busy &&
      !_finished &&
      _config.canSave &&
      _config.state == AppPageState.content;

  @override
  void initState() {
    super.initState();
    _config.changes?.addListener(_changed);
  }

  @override
  void didUpdateWidget(covariant EntityEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config.changes != _config.changes) {
      oldWidget.config.changes?.removeListener(_changed);
      _config.changes?.addListener(_changed);
    }
  }

  @override
  void dispose() {
    _config.changes?.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _clearFailure() {
    if (!mounted || (_failure == null && _fieldErrors.isEmpty)) return;
    setState(() {
      _failure = null;
      _fieldErrors = const {};
    });
  }

  /// Effect-based compatibility adapters may deliver their result here.
  void handleOutcome(EntityEditorOutcome outcome) {
    if (!mounted || _finished) return;
    switch (outcome) {
      case EntityEditorSuccess(:final result):
        setState(() {
          _finished = true;
          _saving = false;
        });
        final continuation = _config.onSuccess;
        if (continuation != null) {
          continuation(result);
        } else {
          Navigator.of(context).pop(result ?? true);
        }
      case EntityEditorFailure(:final messageKey, :final fieldErrors):
        setState(() {
          _failure = messageKey;
          _fieldErrors = fieldErrors;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _formKey.currentState?.validate();
        });
    }
  }

  Future<void> _save() => _submit(
    _config.onSave,
    enabled: _enabled && (!_config.requireDirtyToSave || _config.isDirty()),
  );

  bool get _secondaryEnabled =>
      !_busy &&
      !_finished &&
      _config.state == AppPageState.content &&
      (_config.secondaryAction?.enabled ?? false);

  Future<void> _submitSecondary() async {
    final secondary = _config.secondaryAction;
    if (secondary != null) {
      await _submit(secondary.submit, enabled: _secondaryEnabled);
    }
  }

  Future<void> _submit(
    Future<EntityEditorOutcome?> Function() action, {
    required bool enabled,
  }) async {
    if (!enabled || _formKey.currentState?.validate() != true) return;
    setState(() => _saving = true);
    try {
      final outcome = await action();
      if (outcome != null) handleOutcome(outcome);
    } catch (_) {
      handleOutcome(const EntityEditorFailure(CommonKeys.unknownError));
    } finally {
      if (mounted && !_finished) setState(() => _saving = false);
    }
  }

  VoidCallback? _clearAll() {
    final undo = _config.onClearAll?.call();
    _clearFailure();
    _changed();
    return undo;
  }

  VoidCallback? _restoreOriginal() {
    final undo = _config.onRestoreOriginal?.call();
    _resetValidation();
    return undo;
  }

  void _reset() {
    _config.onReset?.call();
    _resetValidation();
  }

  void _resetValidation() {
    if (!mounted) return;
    setState(() {
      _failure = null;
      _fieldErrors = const {};
      _formKey = GlobalKey<FormState>();
    });
  }

  Future<void> _cancelPage() async {
    if (_busy) return;
    final cancel = _config.onPageCancel;
    if (cancel == null) {
      await Navigator.of(context).maybePop();
      return;
    }
    if (_config.isDirty() && !_finished) {
      final leave = await showConfirmDialog(
        context,
        titleKey: _config.titleKey,
        messageKey: TemplateKeys.unsavedChanges,
        severity: ConfirmDialogSeverity.warning,
      );
      if (!leave || !mounted || _busy) return;
    }
    cancel();
  }

  Widget _content(BuildContext context) {
    final scope = EntityEditorScope(
      formKey: _formKey,
      busy: _busy || !_config.canSave,
      clearFailure: _clearFailure,
      changed: _changed,
      fieldErrorFor: (field) => _fieldErrors[field],
    );
    final fields = _config.builder(context, scope);
    return Form(
      key: _formKey,
      child: _config.legacyColumnSpacing
          ? _legacySpacing(context, fields)
          : FormSection(children: [fields]),
    );
  }

  Widget _stateBody(BuildContext context) => switch (_config.state) {
    AppPageState.loading => const Center(child: AppLoadingIndicator()),
    AppPageState.empty => const AppEmptyState(
      icon: AppIcons.info,
      titleKey: TemplateKeys.emptyTitle,
      descriptionKey: TemplateKeys.emptyDescription,
    ),
    AppPageState.error => FormSection(
      children: [
        if (_config.onRetry != null)
          AppButton(CommonKeys.retry, onPressed: _config.onRetry),
      ],
    ),
    AppPageState.content => _content(context),
  };

  @override
  Widget build(BuildContext context) {
    final dirty = _config.isDirty() && !_finished;
    final error = _config.state == AppPageState.error
        ? _config.loadError ?? TemplateKeys.defaultError
        : _failure;
    if (_config.presentation == EntityEditorPresentation.page) {
      return FormPageTemplate(
        titleKey: _config.titleKey,
        state: _config.state,
        errorKey: error,
        dirty: dirty,
        saving: _busy,
        saveEnabled: _enabled && (!_config.requireDirtyToSave || dirty),
        onSave: _save,
        onCancel: _cancelPage,
        saveLabelKey: _config.saveLabelBuilder?.call() ?? _config.saveLabelKey,
        cancelLabelKey: _config.cancelLabelKey,
        child: FormSection(
          children: [
            if (_config.subtitleKey case final subtitle?) AppText(subtitle),
            if (_failure != null && _config.state == AppPageState.content)
              InlineBanner(
                messageKey: _failure!,
                variant: InlineBannerVariant.error,
              ),
            _stateBody(context),
          ],
        ),
      );
    }
    return AppFormDialog(
      titleKey: _config.titleKey,
      subtitleKey: _config.subtitleKey,
      saveLabelKey: _config.saveLabelBuilder?.call() ?? _config.saveLabelKey,
      cancelLabelKey: _config.cancelLabelKey,
      isEditing: _config.isEditing,
      requireDirtyToSave: _config.requireDirtyToSave,
      useFormActionBar: !_config.legacyColumnSpacing,
      footerSummary: _config.footerSummary,
      secondaryLabelKey: _config.secondaryAction?.labelKey,
      onSecondary: _config.secondaryAction == null ? null : _submitSecondary,
      secondaryEnabled: _secondaryEnabled,
      onClearAll: _config.onClearAll == null ? null : _clearAll,
      onRestoreOriginal: _config.onRestoreOriginal == null
          ? null
          : _restoreOriginal,
      onReset: _config.onReset == null ? null : _reset,
      busy: _busy,
      saveEnabled: _enabled,
      dirty: dirty,
      errorKey: error,
      onSave: _save,
      child: _stateBody(context),
    );
  }

  Widget _legacySpacing(BuildContext context, Widget fields) {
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
