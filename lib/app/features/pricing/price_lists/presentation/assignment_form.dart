import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import '../domain/assignments.dart';
import './assignment_keys.dart';

typedef _K = AssignmentKeys;

class AssignmentForm extends StatefulWidget {
  const AssignmentForm({
    super.key,
    required this.repository,
    this.user,
    this.terminalBranch,
    required this.allowed,
  });
  final AssignmentRepository repository;
  final String? user;
  final int? terminalBranch;
  final bool Function() allowed;
  @override
  State<AssignmentForm> createState() => _FormState();
}

class _FormState extends State<AssignmentForm> {
  late final saveLinks = SaveAssignments(widget.repository, widget.allowed);
  PriceChoices terminals = {}, choices = {};
  ListLinks original = {};
  Set<int> selected = {};
  int? primary, terminal;
  Object? get target => widget.user ?? terminal;
  bool loading = true, failed = false, busy = false;
  AppKey? error;
  bool get dirty => !SaveAssignments.matches(original, selected, primary);
  @override
  void initState() {
    super.initState();
    load();
  }

  void apply(ListLinks links) {
    original = links;
    selected = links.keys.toSet();
    primary = links.keys.where((id) => links[id]!).firstOrNull;
  }

  Future<void> load() async {
    if (busy || !widget.allowed()) return;
    setState(() {
      loading = true;
      failed = false;
      error = null;
    });
    try {
      if (widget.user == null) {
        terminals = await widget.repository.choices(
          terminalBranch: widget.terminalBranch,
        );
        if (!terminals.containsKey(terminal)) terminal = null;
      }
      choices = await widget.repository.choices();
      apply(target == null ? {} : await widget.repository.read(target!));
    } catch (e) {
      fail(e);
    }
    if (mounted) setState(() => loading = false);
  }

  void fail(Object e) {
    failed = true;
    error = e is Failure ? e.messageKey : const ServerFailure().messageKey;
  }

  Future<EntityEditorOutcome?> save() async {
    if (busy || !dirty || !widget.allowed() || target == null) return null;
    setState(() => busy = true);
    try {
      final result = await saveLinks(target!, original, selected, primary);
      if (result == null || !mounted) return null;
      if (result.complete) return const EntityEditorSuccess(true);
      apply(result.actual);
      return const EntityEditorFailure(_K.partial);
    } catch (e) {
      if (mounted) fail(e);
      return EntityEditorFailure(
        e is Failure ? e.messageKey : const ServerFailure().messageKey,
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final available = {
      ...choices,
      for (final id in original.keys)
        if (!choices.containsKey(id)) id: '#$id',
    };
    Widget picker(
      _K label,
      PriceChoices values,
      List<int> ids,
      ValueChanged<List<int>> change,
    ) => CoreEntityPickerField<int>.fromSource(
      label: label.tr(context: context),
      enabled: !busy && (label != _K.terminal || !dirty),
      selectionMode: label == _K.lists
          ? AppEntitySelectionMode.multi
          : AppEntitySelectionMode.single,
      source: EntityPickerSource<int>(
        options: [
          for (final e in values.entries)
            AppEntityOption(value: e.key, label: e.value),
        ],
        unknownItemLabel: _K.none.tr(context: context),
      ),
      selected: ids,
      onChanged: change,
    );
    return EntityEditor(
      config: EntityEditorConfig(
        titleKey: _K.title,
        isDirty: () => dirty,
        saving: busy,
        canSave: widget.allowed() &&
            target != null &&
            (selected.isEmpty || selected.contains(primary)),
        requireDirtyToSave: true,
        state: loading
            ? AppPageState.loading
            : failed
            ? AppPageState.error
            : AppPageState.content,
        loadError: error,
        onRetry: load,
        onSave: save,
        builder: (context, _) => Column(
          spacing: context.ui.spacing.md,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.user == null)
              if (terminals.isEmpty) ...[
                const AppText(_K.noTerminals),
                AppButton(_K.retry, onPressed: load),
              ] else
                picker(
                  _K.terminal,
                  terminals,
                  [if (terminal != null) terminal!],
                  (ids) {
                    terminal = ids.firstOrNull;
                    load();
                  },
                ),
            if (target != null)
              if (available.isEmpty) ...[
                const AppText(_K.none),
                AppButton(_K.retry, onPressed: load),
              ] else ...[
                picker(
                  _K.lists,
                  available,
                  selected.toList(),
                  (ids) => setState(() {
                    selected = ids.toSet();
                    if (!selected.contains(primary)) primary = null;
                    if (selected.length == 1) primary = selected.single;
                  }),
                ),
                if (selected.isNotEmpty)
                  picker(
                    _K.primary,
                    {for (final id in selected) id: available[id]!},
                    [if (primary != null) primary!],
                    (ids) => setState(() => primary = ids.firstOrNull),
                  ),
              ],
          ],
        ),
      ),
    );
  }
}
