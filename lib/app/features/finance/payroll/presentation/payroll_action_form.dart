import 'dart:math';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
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

class PayrollActionForm extends StatefulWidget {
  const PayrollActionForm({
    super.key,
    required this.action,
    required this.data,
    required this.employee,
    required this.cubit,
  });
  final PayrollFormAction action;
  final PayrollData data;
  final PayrollEmployee employee;
  final PayrollEditorCubit cubit;

  @override
  State<PayrollActionForm> createState() => _PayrollActionFormState();
}

class _PayrollActionFormState extends State<PayrollActionForm> {
  late final _amount = TextEditingController(
    text: _setup ? widget.employee.terms?.amount.toPlainString() : null,
  );
  late final _due = TextEditingController(
    text: _setup ? widget.employee.terms?.dueDay.toString() : null,
  );
  late int? _currency = _setup
      ? widget.employee.terms?.amount.currencyId
      : null;
  int? _account;
  int? _advance;
  DateTime? _date;
  Object? _lastPayload;
  String? _request;
  bool _busy = false;
  bool _invalid = false;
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

  Future<void> _submit() async {
    if (_busy) return;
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
      setState(() => _invalid = true);
      return;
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
      _invalid = false;
    });
    final accepted = await showConfirmDialog(
      context,
      titleKey: action.label,
      messageKey: PayrollKeys.confirm,
      severity: ConfirmDialogSeverity.warning,
      onConfirm: () => cubit.submit(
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
      ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (accepted) await cubit.read(data.month);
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
    onChanged: (values) => setState(() => select(values.firstOrNull)),
  );

  @override
  Widget build(BuildContext context) {
    final selectedAdvance = advance;
    final currentCurrency = _currency;
    return AppCard(
      child: FormSection(
        title: widget.action.label,
        children: [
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
                (id) => _advance = id,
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
                (id) => _account = id,
              ),
            if (selectedAdvance != null) ...[
              const AppText(PayrollKeys.advanceBalance),
              AppMoneyText(
                money: selectedAdvance.remaining,
                currency:
                    data.currencies[selectedAdvance.remaining.currencyId]!,
              ),
            ],
            AppDatePickerField(
              label: PayrollKeys.date,
              value: _date ?? data.today,
              lastDate: data.today,
              enabled: !_busy,
              onChanged: (value) => setState(() => _date = value),
            ),
          ],
          AppMoneyInput.amount(
            controller: _amount,
            amountLabel: PayrollKeys.amount,
            enabled: !_busy,
          ),
          if (_invalid) const AppText(PayrollKeys.invalid),
          AppButton(widget.action.label, onPressed: _busy ? null : _submit),
        ],
      ),
    );
  }
}
