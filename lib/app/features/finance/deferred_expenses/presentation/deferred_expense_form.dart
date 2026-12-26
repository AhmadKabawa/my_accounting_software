import 'dart:math';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'deferred_expense_page.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/domain/deferred_expense.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/presentation/deferred_expense_cubit.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/presentation/deferred_expense_keys.dart';

class DeferredExpenseForm extends StatefulWidget {
  const DeferredExpenseForm({
    super.key,
    required this.batch,
    required this.cubit,
    this.expense,
    required this.access,
  });

  final DeferredExpenseBatch batch;
  final DeferredExpenseEditorCubit cubit;
  final DeferredExpense? expense;
  final AccessCubit access;

  @override
  State<DeferredExpenseForm> createState() => _DeferredExpenseFormState();
}

class _DeferredExpenseFormState extends State<DeferredExpenseForm> {
  final _amount = TextEditingController();
  final _notes = TextEditingController();
  int? _category;
  int? _currency;
  ExpenseLookup? _account;
  DateTime? _date;
  Object? _lastPayload;
  String? _requestId;
  bool _dirty = false;
  bool _confirming = false;

  DeferredExpenseBatch get batch => widget.batch;
  DeferredExpense? get expense => widget.expense;
  DateTime get date => _date ?? batch.businessDate;
  DeferredExpenseKeys get action =>
      expense == null ? DeferredExpenseKeys.accrue : DeferredExpenseKeys.settle;

  @override
  void dispose() {
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  bool get _authorized =>
      widget.access.state.selectedBranchId == widget.cubit.branch &&
      widget.access.canOperate(DeferredExpensePage.accrue) &&
      (expense == null || widget.access.can(DeferredExpensePage.pay));

  Future<EntityEditorOutcome?> _submit() async {
    if (_confirming) return null;
    if (!_authorized) return const EntityEditorFailure(ErrorKeys.permission);
    final target = expense;
    final category = _category;
    final account = _account;
    final currency = target == null ? _currency : account?.currencyId;
    final notes = _notes.text.trim();
    Money? money;
    if (currency != null) {
      try {
        money = Money.parse(_amount.text, currency);
      } on FormatException {
        money = null;
      }
    }
    if (money == null ||
        !money.isPositive ||
        (target == null
            ? category == null || notes.isEmpty || notes.length > 500
            : account == null)) {
      return const EntityEditorFailure(DeferredExpenseKeys.invalid);
    }
    final amount = money;
    final at = date;
    final payload = (category, account?.id, target?.id, amount, notes, at);
    if (_lastPayload != payload) {
      _requestId = _newRequestId();
      _lastPayload = payload;
    }
    final request = _requestId!;
    final cubit = widget.cubit;
    setState(() {
      _confirming = true;
    });
    final posted = await showConfirmDialog(
      context,
      titleKey: action,
      messageKey: DeferredExpenseKeys.readyToPost,
      severity: ConfirmDialogSeverity.warning,
      confirmLabelKey: DeferredExpenseKeys.confirmTarget,
      onConfirm: () async {
        if (!_authorized) return ErrorKeys.permission;
        return cubit.submit(
          () => target == null
              ? cubit.remote.post(
                  branch: cubit.branch,
                  category: category!,
                  money: amount,
                  date: at,
                  description: notes,
                  requestId: request,
                )
              : cubit.remote.settle(
                  branch: cubit.branch,
                  accrual: target.id,
                  account: account!.id,
                  source: amount,
                  date: at,
                  requestId: request,
                ),
        );
      },
    );
    if (!mounted) return null;
    setState(() => _confirming = false);
    return posted ? const EntityEditorSuccess(true) : null;
  }

  String _newRequestId() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Widget _picker(
    DeferredExpenseKeys label,
    List<AppEntityOption<int>> options,
    int? selected,
    ValueChanged<int?> onChanged,
  ) => CoreEntityPickerField<int>(
    label: label.tr(context: context),
    options: options,
    selected: selected == null ? const [] : [selected],
    enabled: !_confirming,
    onChanged: (values) => setState(() {
      onChanged(values.firstOrNull);
      _dirty = true;
    }),
  );

  @override
  Widget build(BuildContext context) {
    final target = expense;
    final canSubmit = target == null
        ? batch.categories.isNotEmpty && batch.activeCurrencies.isNotEmpty
        : batch.accounts.isNotEmpty;
    return EntityEditor(
      config: EntityEditorConfig(
        titleKey: action,
        saveLabelKey: action,
        canSave: canSubmit && _authorized,
        onSave: _submit,
        saving: _confirming,
        isDirty: () => _dirty,
        footerSummary: target == null
            ? null
            : Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const AppText(DeferredExpenseKeys.remaining),
                  AppBatchedMoneyText.resolved(
                    money: target.remaining,
                    currency: batch.currencies[target.remaining.currencyId]!,
                  ),
                ],
              ),
        builder: (_, _) => FormSection(
          children: [
            if (target == null) ...[
              _picker(
                DeferredExpenseKeys.category,
                [
                  for (final item in batch.categories)
                    AppEntityOption(value: item.id, label: item.label),
                ],
                _category,
                (id) => _category = id,
              ),
              _picker(
                DeferredExpenseKeys.currency,
                [
                  for (final id in batch.activeCurrencies)
                    AppEntityOption(
                      value: id,
                      label: batch.currencies[id]!.label!,
                    ),
                ],
                _currency,
                (id) => _currency = id,
              ),
              AppTextField(
                controller: _notes,
                labelKey: DeferredExpenseKeys.notes,
                enabled: !_confirming,
                onChanged: (_) => _dirty = true,
              ),
            ] else ...[
              AppText.raw(target.name),
              _picker(
                DeferredExpenseKeys.cash,
                [
                  for (final item in batch.accounts)
                    AppEntityOption(
                      value: item.id,
                      label: item.label,
                      subtitle: batch.currencies[item.currencyId]?.label,
                    ),
                ],
                _account?.id,
                (id) {
                  _account = batch.accounts
                      .where((account) => account.id == id)
                      .firstOrNull;
                },
              ),
            ],
            AppDatePickerField(
              label: DeferredExpenseKeys.date,
              value: date,
              firstDate: target?.date,
              lastDate: batch.businessDate,
              enabled: !_confirming,
              onChanged: (value) => setState(() {
                _date = value;
                _dirty = true;
              }),
            ),
            AppMoneyInput.amount(
              controller: _amount,
              amountLabel: DeferredExpenseKeys.amount,
              enabled: !_confirming,
              onAmountChanged: (_) => _dirty = true,
            ),
          ],
        ),
      ),
    );
  }
}
