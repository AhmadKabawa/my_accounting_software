import 'dart:math';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'payroll_access.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/features/finance/payroll/data/payroll_remote.dart';
import 'package:accounting_software/app/features/finance/payroll/domain/payroll.dart';
import 'package:accounting_software/app/features/finance/payroll/presentation/payroll_cubit.dart';
import 'package:accounting_software/app/features/finance/payroll/presentation/payroll_keys.dart';

enum PayrollFormAction {
  setup(PayrollKeys.saveTerms),
  pay(PayrollKeys.pay, PayrollMovement.pay),
  advance(PayrollKeys.advance, PayrollMovement.advance),
  apply(PayrollKeys.apply, PayrollMovement.apply);

  const PayrollFormAction(this.label, [this.movement]);
  final PayrollKeys label;
  final PayrollMovement? movement;
}

Future<bool> showPayrollAction(
  BuildContext context, {
  required PayrollFormAction action,
  required PayrollData data,
  required PayrollEmployee employee,
  required PayrollEditorCubit cubit,
  required AccessCubit access,
}) async {
  if (!PayrollAccess.operates(access, cubit.branch) ||
      (action.movement != null && !access.can(PayrollAccess.pay))) {
    return false;
  }
  return await showTransactionDialog<bool>(
        context,
        (_) => PayrollActionForm(
          action: action,
          data: data,
          employee: employee,
          cubit: cubit,
          access: access,
        ),
      ) ??
      false;
}

class PayrollActionForm extends StatefulWidget {
  const PayrollActionForm({
    super.key,
    required this.action,
    required this.data,
    required this.employee,
    required this.cubit,
    required this.access,
  });
  final PayrollFormAction action;
  final PayrollData data;
  final PayrollEmployee employee;
  final PayrollEditorCubit cubit;
  final AccessCubit access;

  @override
  State<PayrollActionForm> createState() => _PayrollActionFormState();
}

class _PayrollActionFormState extends State<PayrollActionForm> {
  late final _amount = TextEditingController(text: _suggestedAmount());
  late final _due = TextEditingController(
    text: _setup ? widget.employee.terms?.dueDay.toString() : null,
  );
  late int? _currency = _setup
      ? widget.employee.terms?.amount.currencyId
      : null;
  late int? _account = _setup || _apply
      ? null
      : data.defaultCash(employee.accrual?.remaining.currencyId)?.id;
  late int? _advance = _apply
      ? data.advances
            .where(
              (row) =>
                  row.employee == employee.id &&
                  row.remaining.currencyId ==
                      employee.accrual?.remaining.currencyId,
            )
            .firstOrNull
            ?.id
      : null;
  DateTime? _date;
  bool _dirty = false;

  String? _suggestedAmount() {
    if (_setup) return employee.terms?.amount.toPlainString();
    final remaining = employee.accrual?.remaining;
    if (remaining == null || !remaining.isPositive) return null;
    if (_apply && advance?.remaining.currencyId == remaining.currencyId) {
      final available = advance!.remaining;
      return (available < remaining ? available : remaining).toPlainString();
    }
    return widget.action == PayrollFormAction.pay &&
            account?.currency == remaining.currencyId
        ? remaining.toPlainString()
        : null;
  }

  Object? _lastPayload;
  String? _request;
  bool _busy = false;
  PayrollData get data => widget.data;
  PayrollEmployee get employee => widget.employee;
  bool get _setup => widget.action == PayrollFormAction.setup;
  bool get _apply => widget.action == PayrollFormAction.apply;
  PayrollAdvance? get advance =>
      data.advances.where((row) => row.id == _advance).firstOrNull;
  PayrollAccount? get account =>
      data.accounts.where((row) => row.id == _account).firstOrNull;

  @override
  void dispose() {
    _amount.dispose();
    _due.dispose();
    super.dispose();
  }

  Future<EntityEditorOutcome?> _submit() async {
    if (_busy) return null;
    if (!PayrollAccess.operates(widget.access, widget.cubit.branch) ||
        (!_setup && !widget.access.can(PayrollAccess.pay))) {
      return const EntityEditorFailure(ErrorKeys.permission);
    }
    final unit = _setup
        ? _currency
        : _apply
        ? advance?.remaining.currencyId
        : account?.currency;
    final due = int.tryParse(_due.text);
    Money? money;
    if (unit != null) {
      try {
        money = Money.parse(_amount.text, unit);
      } on FormatException {
        money = null;
      }
    }
    if (money == null ||
        !money.isPositive ||
        (_setup && (due == null || due < 1 || due > 31))) {
      return const EntityEditorFailure(PayrollKeys.invalid);
    }
    final cubit = widget.cubit;
    final action = widget.action;
    final amount = money;
    final date = _date ?? data.today;
    final accrual = action == PayrollFormAction.advance
        ? null
        : employee.accrual?.id;
    final employeeId = employee.id;
    final requestedAccount = _account;
    final requestedAdvance = _advance;
    final payload = (
      action,
      date,
      amount,
      accrual,
      requestedAdvance,
      requestedAccount,
    );
    if (_lastPayload != payload) {
      _lastPayload = payload;
      _request = _setup ? null : _requestId();
    }
    setState(() {
      _busy = true;
    });
    final accepted = await showConfirmDialog(
      context,
      titleKey: action.label,
      messageKey: PayrollKeys.confirm,
      severity: ConfirmDialogSeverity.warning,
      onConfirm: () {
        if (!PayrollAccess.operates(widget.access, cubit.branch) ||
            (!_setup && !widget.access.can(PayrollAccess.pay))) {
          return Future.value(ErrorKeys.permission);
        }
        return cubit.submit(
          () => _setup
              ? cubit.remote.save(cubit.branch, employeeId, amount, due!)
              : cubit.remote.move(
                  branch: cubit.branch,
                  employee: employeeId,
                  movement: action.movement!,
                  date: date,
                  amount: amount,
                  request: _request!,
                  accrual: accrual,
                  account: requestedAccount,
                  advance: requestedAdvance,
                ),
        );
      },
    );
    if (!mounted) return null;
    setState(() => _busy = false);
    return accepted ? const EntityEditorSuccess(true) : null;
  }

  String _requestId() {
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
    PayrollKeys label,
    List<AppEntityOption<int>> options,
    int? value,
    ValueChanged<int?> select,
  ) => CoreEntityPickerField<int>(
    label: label.tr(context: context),
    options: options,
    selected: value == null ? const [] : [value],
    enabled: !_busy,
    onChanged: (values) => setState(() {
      select(values.firstOrNull);
      _dirty = true;
    }),
  );

  @override
  Widget build(BuildContext context) {
    final selectedAdvance = advance;
    final currentCurrency = _currency;
    return EntityEditor(
      config: EntityEditorConfig(
        titleKey: widget.action.label,
        saveLabelKey: widget.action.label,
        isDirty: () => _dirty,
        saving: _busy,
        onSave: _submit,
        builder: (context, scope) => FormSection(
          children: [
            AppText.raw(employee.name),
            if (_setup) ...[
              _picker(
                PayrollKeys.currency,
                [
                  for (final currency in data.activeCurrencies)
                    AppEntityOption(
                      value: currency,
                      label: data.currencies[currency]!.label!,
                    ),
                  if (currentCurrency != null &&
                      !data.activeCurrencies.contains(currentCurrency))
                    AppEntityOption(
                      value: currentCurrency,
                      label: data.currencies[currentCurrency]!.label!,
                      isActive: false,
                    ),
                ],
                _currency,
                (choice) => _currency = choice,
              ),
              AppTextField(
                controller: _due,
                labelKey: PayrollKeys.dueDay,
                enabled: !_busy,
                keyboardType: TextInputType.number,
                onChanged: (_) => _dirty = true,
              ),
            ] else ...[
              if (_apply)
                _picker(
                  PayrollKeys.advanceChoice,
                  [
                    for (final row in data.advances.where(
                      (row) => row.employee == employee.id,
                    ))
                      AppEntityOption(
                        value: row.id,
                        label: DateOnly.format(context, row.date),
                        subtitle: '#${row.id}',
                      ),
                  ],
                  _advance,
                  (id) {
                    _advance = id;
                    _amount.text = _suggestedAmount() ?? '';
                  },
                )
              else
                _picker(
                  PayrollKeys.account,
                  [
                    for (final row in data.accounts)
                      AppEntityOption(
                        value: row.id,
                        label: row.name,
                        subtitle: data.currencies[row.currency]?.label,
                      ),
                  ],
                  _account,
                  (id) {
                    _account = id;
                    _amount.text = _suggestedAmount() ?? '';
                  },
                ),
              if (selectedAdvance != null) ...[
                const AppText(PayrollKeys.advanceBalance),
                AppMoneyDisplayBatch(
                  kind: AppMoneyBatchKind.book,
                  amounts: [selectedAdvance.remaining],
                  child: AppBatchedMoneyText(
                    money: selectedAdvance.remaining,
                    currency:
                        data.currencies[selectedAdvance.remaining.currencyId]!,
                  ),
                ),
              ],
              AppDatePickerField(
                label: PayrollKeys.date,
                value: _date ?? data.today,
                lastDate: data.today,
                enabled: !_busy,
                onChanged: (value) => setState(() {
                  _date = value;
                  _dirty = true;
                }),
              ),
            ],
            AppMoneyInput.amount(
              controller: _amount,
              amountLabel: PayrollKeys.amount,
              enabled: !_busy,
              onAmountChanged: (_) => _dirty = true,
            ),
          ],
        ),
      ),
    );
  }
}
