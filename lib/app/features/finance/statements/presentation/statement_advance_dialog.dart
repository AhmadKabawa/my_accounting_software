import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import '../data/statement_documents_repository.dart';
import '../domain/statement_documents.dart';
import 'statement_keys.dart';
import 'statement_list_cubit.dart';
import 'statement_totals.dart';

Future<bool?> showStatementAdvanceDialog(
  BuildContext context,
  StatementListCubit cubit,
  List<StatementOpenDocument> documents,
) => showTransactionDialog<bool>(
  context,
  (_) => _AdvanceEditor(
    cubit: cubit,
    documents: documents
        .where((d) => cubit.operableBranches.contains(d.branchId))
        .toList(),
  ),
);

class _AdvanceEditor extends StatefulWidget {
  const _AdvanceEditor({required this.cubit, required this.documents});
  final StatementListCubit cubit;
  final List<StatementOpenDocument> documents;
  @override
  State<_AdvanceEditor> createState() => _AdvanceEditorState();
}

class _AdvanceEditorState extends State<_AdvanceEditor> {
  final _amounts = <StatementOpenDocument, TextEditingController>{};
  List<StatementOpenDocument> _selected = [];
  DateTime _date = DateTime.now();
  AdvanceApplicationFailure? _failure;
  bool _busy = false;

  StatementAdvanceApplication? get _draft {
    if (_selected.isEmpty) return null;
    try {
      return StatementAdvanceApplication(
        partyId: widget.cubit.party.id,
        currencyId: widget.cubit.currency.id,
        date: _date,
        allocations: [
          for (final document in _selected)
            StatementAllocation(
              document,
              Money.parse(
                _amounts[document]!.text,
                document.remaining.currencyId,
              ),
            ),
        ],
      );
    } on FormatException {
      return null;
    }
  }

  Future<EntityEditorOutcome?> _save() async {
    final draft = _draft;
    if (_busy ||
        draft == null ||
        !draft.isValid(widget.cubit.operableBranches)) {
      return const EntityEditorFailure(ErrorKeys.validation);
    }
    setState(() {
      _busy = true;
      _failure = null;
    });
    final confirmed = await showConfirmDialog(
      context,
      titleKey: StatementKeys.applyAdvance,
      messageKey: StatementKeys.confirmApply,
      severity: ConfirmDialogSeverity.warning,
    );
    if (!mounted) return null;
    if (!confirmed) {
      setState(() => _busy = false);
      return null;
    }
    if (!widget.cubit.canRead ||
        !draft.isValid(widget.cubit.operableBranches)) {
      setState(() => _busy = false);
      return const EntityEditorFailure(ErrorKeys.permission);
    }
    final result = await widget.cubit.documentsRepository.apply(
      draft,
      widget.cubit.operableBranches,
    );
    if (mounted)
      setState(() {
        _busy = false;
      });
    return result.fold((f) {
      if (mounted && f is AdvanceApplicationFailure)
        setState(() => _failure = f);
      return EntityEditorFailure(f.messageKey);
    }, (_) => const EntityEditorSuccess(true));
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.cubit.currency;
    final draft = _draft;
    final valid = draft?.isValid(widget.cubit.operableBranches) ?? false;
    return EntityEditor(
      config: EntityEditorConfig(
        titleKey: StatementKeys.applyAdvance,
        saveLabelKey: StatementKeys.applyAdvance,
        isDirty: () => _selected.isNotEmpty,
        canSave: !_busy && valid,
        saving: _busy,
        onSave: _save,
        footerSummary: AppMoneyDisplayBatch(
          amounts: const [],
          kind: AppMoneyBatchKind.book,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.cubit.advanceBalance case final before?) ...[
                const AppText(StatementKeys.advanceBalance),
                statementAmount(before, c),
              ],
              if (draft != null && valid) ...[
                const AppText(StatementKeys.requested),
                statementAmount(draft.total, c),
                const AppText(StatementKeys.documentRemainingAfter),
                statementAmount(draft.documentsRemainingAfter, c),
                const AppText(StatementKeys.advanceAfterRefresh),
              ],
              if (_failure case final failure?) ...[
                const AppText(StatementKeys.available),
                statementAmount(failure.available, c),
                const AppText(StatementKeys.requested),
                statementAmount(failure.requested, c),
              ],
            ],
          ),
        ),
        builder: (_, scope) => AppMoneyDisplayBatch(
          amounts: const [],
          kind: AppMoneyBatchKind.book,
          child: FormSection(
            children: [
              const AppText(StatementKeys.advanceScope),
              const AppText(StatementKeys.advanceSelect),
              CoreEntityPickerField<StatementOpenDocument>(
                label: StatementKeys.document.tr(context: context),
                selected: _selected,
                selectionMode: AppEntitySelectionMode.multi,
                enabled: !_busy,
                options: [
                  for (final doc in widget.documents)
                    if (_selected.isEmpty ||
                        (doc.branchId == _selected.first.branchId &&
                            doc.kind == _selected.first.kind))
                      AppEntityOption(value: doc, label: doc.number),
                ],
                onChanged: (values) => setState(() {
                  _selected = values;
                  for (final doc in values) {
                    _amounts.putIfAbsent(doc, TextEditingController.new);
                  }
                  _failure = null;
                }),
              ),
              for (final doc in _selected) ...[
                AppText.raw(doc.number),
                const AppText(StatementKeys.remaining),
                statementAmount(doc.remaining, c),
                const AppText(StatementKeys.due),
                AppDateText(value: doc.due, dateOnly: true),
                AppTextField(
                  controller: _amounts[doc]!,
                  labelKey: StatementKeys.allocation,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  enabled: !_busy,
                  onChanged: (_) => setState(() => _failure = null),
                ),
              ],
              AppDatePickerField(
                label: StatementKeys.date,
                value: _date,
                enabled: !_busy,
                onChanged: (date) {
                  if (date != null) setState(() => _date = date);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    for (final controller in _amounts.values) {
      controller.dispose();
    }
    super.dispose();
  }
}
