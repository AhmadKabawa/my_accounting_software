import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import '../domain/cash.dart';
import './cash_keys.dart';
import './cash_list_cubit.dart';

typedef _K = CashCountKeys;
Future<void> openCashCount(
  BuildContext context,
  CashCountListCubit cubit,
  CashCountRecord? row,
) async {
  if (!cubit.allowed) return;
  await showTransactionDialog<bool>(
    context,
    (_) => BlocBuilder<AccessCubit, AccessState>(
      bloc: cubit.access,
      builder: (context, state) => cubit.allowed
          ? _CountForm(cubit, row)
          : EntityEditor(
              config: EntityEditorConfig(
                titleKey: _K.title,
                state: AppPageState.error,
                loadError: ErrorKeys.permission,
                isDirty: () => false,
                onSave: () async => null,
                builder: (_, _) => const SizedBox.shrink(),
              ),
            ),
    ),
  );
  if (cubit.allowed) await cubit.refresh();
}

class _CountForm extends StatefulWidget {
  const _CountForm(this.cubit, this.row);
  final CashCountListCubit cubit;
  final CashCountRecord? row;
  @override
  State<_CountForm> createState() => _CountFormState();
}

class _CountFormState extends State<_CountForm> {
  final count = TextEditingController(), reason = TextEditingController();
  CashCountListCubit get c => widget.cubit;
  late final submit = SubmitCount(
    c.repo,
    c.branch!,
    c.user!,
    () => mounted && c.allowed && (!reverse || c.canReverse),
  );
  CashAccount? account;
  List<CashAccount> options = [];
  Money? expected;
  CashCountRecord? row;
  AppKey? error;
  bool loading = true, busy = false, failed = false, stale = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    count.dispose();
    reason.dispose();
    super.dispose();
  }

  Future<void> load([CashAccount? selected]) async {
    if (!c.allowed || busy) return;
    setState(() {
      loading = true;
      error = null;
      failed = false;
    });
    try {
      if (widget.row != null) {
        row = await c.repo.find(c.branch!, widget.row!);
        if (row == null) throw const NotFoundFailure();
      } else if (selected == null) {
        options = await c.repo.accounts(c.branch!);
      } else {
        account = selected;
        count.clear();
        reason.clear();
        expected = await c.repo.balance(c.branch!, selected);
      }
    } catch (e) {
      failed = true;
      error = e is Failure ? e.messageKey : const ServerFailure().messageKey;
    }
    if (mounted) setState(() => loading = false);
  }

  bool get reverse => row?.kind == 'POSTED';
  bool get actionable =>
      row == null ||
      (!stale && !row!.reversal && (reverse ? c.canReverse : row!.kind == 'DRAFT'));
  Money? get amount => account?.parse(count.text);
  Future<EntityEditorOutcome?> save() async {
    if (busy || !c.allowed) return null;
    if (!actionable) return const EntityEditorSuccess(false);
    setState(() => busy = true);
    try {
      if (row != null &&
          !await showConfirmDialog(
            context,
            titleKey: reverse ? _K.reverse : _K.post,
            messageKey: _K.confirm,
            severity: ConfirmDialogSeverity.critical,
            targetName: row!.account.name,
          )) {
        return null;
      }
      if (!mounted || !c.allowed) return null;
      final draft =
          row ??
          CashCountRecord(
            0,
            account!,
            DateTime.now().toUtc(),
            'DRAFT',
            expected!,
            amount!,
            reason.text.trim(),
            false,
          );
      final result = await submit(draft, reversalReason: reason.text);
      return result == null ? null : const EntityEditorSuccess(true);
    } on RecountRequired {
      if (!mounted) return null;
      stale = row != null;
      if (!stale) {
        count.clear();
        reason.clear();
        account = null;
        expected = null;
      }
      return const EntityEditorFailure(_K.stale);
    } catch (e) {
      return EntityEditorFailure(e is Failure ? e.messageKey : _K.uncertain);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final valid = row == null
        ? amount != null &&
              expected != null &&
              (amount == expected || reason.text.trim().isNotEmpty)
        : !actionable || !reverse || reason.text.trim().isNotEmpty;
    return EntityEditor(
      config: EntityEditorConfig(
        titleKey: widget.row == null ? _K.add : _K.title,
        isDirty: () => count.text.isNotEmpty || reason.text.isNotEmpty,
        saving: busy,
        canSave: c.allowed && valid,
        saveLabelKey: !actionable
            ? _K.close
            : row == null
            ? CommonKeys.save
            : reverse
            ? _K.reverse
            : _K.post,
        state: loading
            ? AppPageState.loading
            : failed
            ? AppPageState.error
            : AppPageState.content,
        loadError: error,
        footerSummary: !failed && !loading && amount != null && expected != null
            ? Wrap(
                spacing: context.ui.spacing.sm,
                children: [
                  const AppText(_K.value),
                  AppText.raw(account!.format(amount! - expected!)),
                ],
              )
            : null,
        onRetry: () => load(account),
        onSave: save,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: context.ui.spacing.sm,
          children: [
            if (row != null)
              CashSummary(row!)
            else if (options.isEmpty) ...[
              const AppText(_K.noCash),
              AppButton(_K.retry, onPressed: () => load()),
            ] else ...[
              CoreEntityPickerField<int>.fromSource(
                label: _K.account.tr(context: context),
                enabled: !busy,
                selected: [if (account != null) account!.id],
                source: EntityPickerSource<int>(
                  unknownItemLabel: _K.noCash.tr(context: context),
                  options: [
                    for (final a in options)
                      AppEntityOption(
                        value: a.id,
                        label: '${a.name} · ${a.code}',
                      ),
                  ],
                ),
                onChanged: (ids) {
                  if (ids.isNotEmpty) {
                    load(options.firstWhere((a) => a.id == ids.first));
                  } else {
                    setState(() {
                      account = null;
                      expected = null;
                      count.clear();
                      reason.clear();
                    });
                  }
                },
              ),
              if (expected != null) ...[
                const AppText(_K.expected),
                AppText.raw(account!.format(expected!)),
                AppTextField(
                  controller: count,
                  labelKey: _K.counted,
                  enabled: !busy,
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ],
            if (row == null && expected != null || reverse && actionable)
              AppTextField(
                controller: reason,
                labelKey: reverse ? _K.reverseReason : _K.reason,
                isRequired: reverse || amount != expected,
                enabled: !busy,
                onChanged: (_) => setState(() {}),
              ),
          ],
        ),
      ),
    );
  }
}

class CashSummary extends StatelessWidget {
  const CashSummary(this.record, {super.key});
  final CashCountRecord record;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: context.ui.spacing.sm,
    children: [
      AppText.raw(record.label),
      AppText(_K.kindLabel(record.kind)),
      AppDateText(value: record.date),
      for (final item in [
        (_K.expected, record.account.format(record.expected)),
        (_K.counted, record.account.format(record.counted)),
        (_K.value, record.summary),
        if (record.reason.isNotEmpty) (_K.reason, record.reason),
      ])
        Wrap(
          spacing: context.ui.spacing.sm,
          children: [AppText(item.$1), AppText.raw(item.$2)],
        ),
    ],
  );
}
