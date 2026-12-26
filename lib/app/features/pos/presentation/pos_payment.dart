import 'dart:async';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_divider/app_divider.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

class PosPayment extends StatefulWidget {
  const PosPayment({
    super.key,
    required this.controller,
    required this.accounts,
    required this.draft,
  });
  final PosController controller;
  final List<PosJson> accounts;
  final PosJson draft;
  @override
  State<PosPayment> createState() => _PosPaymentState();
}

class _Tender {
  _Tender(this.account, this.method, String initial)
    : amount = TextEditingController(text: initial);
  int account;
  String method;
  final TextEditingController amount;
  void dispose() => amount.dispose();
}

class _PosPaymentState extends State<PosPayment> {
  PosController get c => widget.controller;
  int get currency => widget.draft['currency_id'] as int;
  Decimal get total => posDecimal(widget.draft['total_amount']);
  final tenders = <_Tender>[];
  final change = TextEditingController();
  DateTime? dueDate;
  int? changeAccount, changeParent;
  PosJson? plan;
  bool busy = false;
  int _revision = 0;
  Timer? debounce;
  bool autoChange = true;
  PosJson account(int id) =>
      widget.accounts.firstWhere((a) => a['account_id'] == id);
  String defaultMethod(PosJson a) =>
      a['account_type'] == 'CASH' ? 'CASH' : 'CARD';
  @override
  void initState() {
    super.initState();
    final exact = widget.accounts.where(
      (a) => a['account_type'] == 'CASH' && a['currency_id'] == currency,
    );
    if (exact.isNotEmpty) {
      tenders.add(
        _Tender(exact.first['account_id'] as int, 'CASH', total.toString()),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _preview();
      });
    }
  }

  @override
  void dispose() {
    debounce?.cancel();
    for (final line in tenders) {
      line.dispose();
    }
    change.dispose();
    super.dispose();
  }

  List<PosJson> _tenders({int? excluding}) => [
    for (final (index, t) in tenders.indexed)
      if (index != excluding)
        {
          'account_id': t.account,
          'method': t.method,
          'amount': posDecimal(posNumber(t.amount.text)).toString(),
        },
  ];
  PosJson? _change() {
    if (changeAccount == null ||
        change.text.trim().isEmpty ||
        posDecimal(posNumber(change.text)) == Decimal.zero)
      return null;
    return {
      'account_id': changeAccount,
      'parent_index': changeParent,
      'amount': posDecimal(posNumber(change.text)).toString(),
    };
  }

  void _dirty() {
    debounce?.cancel();
    setState(() {
      _revision++;
      plan = null;
    });
    debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted &&
          !busy &&
          tenders.every((t) => t.amount.text.trim().isNotEmpty))
        _preview();
    });
  }

  Future<void> _preview() async {
    if (busy) return;
    final revision = _revision;
    setState(() => busy = true);
    c.notice = null;
    c.changed();
    try {
      final result = await c.repo.rpc('pos_payment_preview', {
        'p_session': c.session,
        'p_currency': currency,
        'p_uuid': c.basket!.uuid,
        'p_tenders': _tenders(),
        'p_change': _change(),
      });
      if (mounted && revision == _revision) {
        setState(() => plan = result);
        final excess = -posDecimal(result['remaining']);
        // Exact same-currency cash overpayment can propose change immediately.
        // Foreign cash change stays an explicit choice and is validated by RPC.
        if (autoChange && excess > Decimal.zero && _change() == null) {
          final parent = tenders.indexWhere(
            (t) =>
                t.method == 'CASH' &&
                account(t.account)['currency_id'] == currency &&
                posDecimal(posNumber(t.amount.text)) >= excess,
          );
          if (parent >= 0) {
            setState(() {
              changeParent = parent;
              changeAccount = tenders[parent].account;
              change.text = excess.toString();
              autoChange = false;
            });
            _dirty();
          }
        }
      }
    } catch (e) {
      c.report(e);
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (revision != _revision &&
            debounce?.isActive != true &&
            tenders.every((t) => t.amount.text.trim().isNotEmpty))
          _dirty();
      }
    }
  }

  Future<void> _complete() async {
    if (busy || plan == null || !c.online) return;
    final remaining = posDecimal(plan!['remaining']);
    if (remaining < Decimal.zero) {
      c.notice = PosKeys.invalidAmount;
      c.changed();
      return;
    }
    if (remaining > Decimal.zero) {
      if (c.basket!.customerId == null) {
        c.notice = PosKeys.creditCustomerRequired;
        c.changed();
        return;
      }
      if (dueDate == null) {
        c.notice = PosKeys.creditDueDateRequired;
        c.changed();
        return;
      }
      setState(() => busy = true);
      if (!await posConfirm(context, PosKeys.credit)) {
        if (mounted) setState(() => busy = false);
        return;
      }
    }
    if (!mounted) return;
    final request = <String, dynamic>{
      'p_session': c.session,
      'p_uuid': c.basket!.uuid,
      'p_header': {
        ...c.basket!.header,
        if (remaining > Decimal.zero)
          'due_date': DateOnly.toApiString(dueDate!),
      },
      'p_items': c.basket!.items,
      'p_tenders': _tenders(),
      'p_change': _change(),
      'p_expected_total': plan!['total'],
      'p_expected_plan': plan!['plan'],
      'p_accept_credit': remaining > Decimal.zero,
    };
    setState(() => busy = true);
    await c.submit(request);
    if (!mounted) return;
    if (c.basket!.receipt != null || c.basket!.pending != null) {
      Navigator.pop(context);
    } else {
      // A definite rejection stays in the dialog, preserving tender input.
      setState(() {
        busy = false;
        plan = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<PosController, int>(
    bloc: c,
    builder: (context, _) => _buildDialog(context),
  );

  Widget _buildDialog(BuildContext context) {
    final remaining = plan == null ? null : posDecimal(plan!['remaining']);
    final cash = widget.accounts
        .where((a) => a['account_type'] == 'CASH')
        .toList();
    final canConfirm =
        remaining != null &&
        !busy &&
        c.online &&
        remaining >= Decimal.zero &&
        (remaining == Decimal.zero || c.basket!.customerId != null);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter): () {
          if (canConfirm) _complete();
        },
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (!busy) Navigator.pop(context);
        },
      },
      child: Focus(
        autofocus: true,
        child: AlertDialog(
          title: const AppText(PosKeys.pay),
          content: SizedBox(
            width: AppComponentSize.transactionDialogWidth.of(context),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  posMoney(c, Money(total, currency), large: true),
                  const AppText(PosKeys.tax),
                  posMoney(c, Money.fromRaw(widget.draft['tax'], currency)),
                  const AppText(PosKeys.rounding),
                  posMoney(
                    c,
                    Money.fromRaw(widget.draft['rounding_amount'], currency),
                  ),
                  if (c.basket!.customerName != null)
                    AppText.raw(c.basket!.customerName!),
                  for (var i = 0; i < tenders.length; i++) _line(i),
                  AppButton(
                    PosKeys.addTender,
                    onPressed: busy || widget.accounts.isEmpty
                        ? null
                        : () {
                            final a = widget.accounts.first;
                            setState(
                              () => tenders.add(
                                _Tender(
                                  a['account_id'] as int,
                                  defaultMethod(a),
                                  '',
                                ),
                              ),
                            );
                            _dirty();
                          },
                    variant: AppButtonVariant.outlined,
                  ),
                  if (cash.isNotEmpty &&
                      tenders.any((t) => t.method == 'CASH')) ...[
                    const AppDivider(),
                    PosPicker<int>(
                      label: PosKeys.change,
                      selected: changeAccount,
                      clearable: true,
                      options: cash
                          .map(
                            (a) => AppEntityOption(
                              value: a['account_id'] as int,
                              label: posCurrencyName(
                                c,
                                a['currency_id'] as int,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        autoChange = false;
                        changeAccount = v;
                        _dirty();
                      },
                      enabled: !busy,
                    ),
                    if (changeAccount != null) ...[
                      PosPicker<int>(
                        label: PosKeys.account,
                        selected: changeParent,
                        options: [
                          for (var i = 0; i < tenders.length; i++)
                            if (tenders[i].method == 'CASH')
                              AppEntityOption(
                                value: i,
                                label: account(
                                  tenders[i].account,
                                )['account_name'].toString(),
                              ),
                        ],
                        onChanged: (v) {
                          changeParent = v;
                          _dirty();
                        },
                        enabled: !busy,
                      ),
                      AppMoneyInput.amount(
                        controller: change,
                        amountLabel: PosKeys.change,
                        onAmountChanged: (_) => _dirty(),
                        enabled: !busy,
                      ),
                    ],
                  ],
                  if (busy) const Center(child: AppLoadingIndicator()),
                  if (plan != null) ...[
                    for (final line in posRows(plan!['tenders']))
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(posMethodKey(line['method'])),
                          posMoney(
                            c,
                            Money.fromRaw(
                              line['amount'],
                              line['currency_id'] as int,
                            ),
                          ),
                          AppText.raw(
                            '${PosKeys.exchangeRate.tr(context: context)}: 1 ${posCurrencyName(c, line['currency_id'] as int)} = ${line['settlement_rate']} ${posCurrencyName(c, currency)}',
                          ),
                          if (DateTime.tryParse(
                                (line['source_rate_at'] ??
                                        line['target_rate_at'])
                                    .toString(),
                              )
                              case final DateTime rateDate)
                            AppDateText(value: rateDate),
                          const AppText(PosKeys.equivalent),
                          posMoney(c, Money.fromRaw(line['settled'], currency)),
                        ],
                      ),
                    const AppText(PosKeys.paid),
                    posMoney(c, Money(posDecimal(plan!['paid']), currency)),
                    const AppText(PosKeys.remaining),
                    posMoney(c, Money(remaining!, currency), large: true),
                    if (plan!['change'] case final Map<String, dynamic> v) ...[
                      const AppText(PosKeys.change),
                      posMoney(
                        c,
                        Money.fromRaw(v['amount'], v['currency_id'] as int),
                        large: true,
                      ),
                    ],
                    if (remaining > Decimal.zero &&
                        c.basket!.customerId == null)
                      const AppText(PosKeys.creditCustomerRequired),
                    if (remaining > Decimal.zero &&
                        c.basket!.customerId != null) ...[
                      if (c.customerContext case final info?) ...[
                        const AppText(PosKeys.previousBalance),
                        for (final balance in posRows(info['balances'] ?? []))
                          posMoney(
                            c,
                            Money.fromRaw(
                              balance['balance'],
                              balance['currency_id'] as int,
                            ),
                          ),
                        if (info['credit_limit'] != null &&
                            info['credit_limit_currency_id'] != null) ...[
                          const AppText(PosKeys.creditLimit),
                          posMoney(
                            c,
                            Money.fromRaw(
                              info['credit_limit'],
                              info['credit_limit_currency_id'] as int,
                            ),
                          ),
                          if (info['credit_used'] != null) ...[
                            const AppText(PosKeys.creditUsed),
                            posMoney(
                              c,
                              Money.fromRaw(
                                info['credit_used'],
                                info['credit_limit_currency_id'] as int,
                              ),
                            ),
                          ],
                        ],
                      ],
                      AppDatePickerField(
                        label: PosKeys.dueDate,
                        value: dueDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime(DateTime.now().year + 5),
                        onChanged: (value) => setState(() => dueDate = value),
                        enabled: !busy,
                        isRequired: true,
                      ),
                    ],
                  ],
                  PosNotice(controller: c),
                ],
              ),
            ),
          ),
          actions: [
            AppButton(
              PosKeys.cancel,
              onPressed: busy ? null : () => Navigator.pop(context),
              variant: AppButtonVariant.outlined,
            ),
            AppButton(
              PosKeys.preview,
              onPressed: busy ? null : _preview,
              variant: AppButtonVariant.outlined,
            ),
            PosAction(
              PosKeys.finish,
              primary: true,
              large: true,
              onPressed: canConfirm ? _complete : null,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _remainingTender(int index) async {
    if (busy) return;
    final tender = tenders[index];
    setState(() => busy = true);
    try {
      final result = await c.repo.rpc('pos_remaining_tender', {
        'p_session': c.session,
        'p_uuid': c.basket!.uuid,
        'p_tenders': _tenders(excluding: index),
        'p_account': tender.account,
        'p_method': tender.method,
      });
      if (!mounted) return;
      tender.amount.text = result['amount'].toString();
      _dirty();
    } catch (e) {
      c.report(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _line(int index) {
    final t = tenders[index];
    final a = account(t.account);
    final methods = a['account_type'] == 'CASH'
        ? {'CASH': PosKeys.cash}
        : {
            'CARD': PosKeys.card,
            'BANK_TRANSFER': PosKeys.transfer,
            'E_WALLET': PosKeys.wallet,
          };
    return Column(
      children: [
        PosPicker<int>(
          label: PosKeys.account,
          selected: t.account,
          enabled: !busy,
          options: widget.accounts
              .map(
                (a) => AppEntityOption(
                  value: a['account_id'] as int,
                  label:
                      '${a['account_name']} · ${posCurrencyName(c, a['currency_id'] as int)}',
                ),
              )
              .toList(),
          onChanged: (id) {
            if (id != null) {
              t.account = id;
              t.method = defaultMethod(account(id));
              changeParent = null;
              _dirty();
            }
          },
        ),
        PosPicker<String>(
          label: PosKeys.method,
          selected: t.method,
          enabled: !busy,
          options: methods.entries
              .map(
                (e) => AppEntityOption(
                  value: e.key,
                  label: e.value.tr(context: context),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) {
              t.method = v;
              _dirty();
            }
          },
        ),
        AppMoneyInput.amount(
          controller: t.amount,
          amountLabel: PosKeys.amount,
          enabled: !busy,
          onAmountChanged: (_) => _dirty(),
        ),
        Wrap(
          spacing: context.ui.spacing.sm,
          children: [
            AppButton(
              PosKeys.exact,
              onPressed: busy ? null : () => _remainingTender(index),
              variant: AppButtonVariant.outlined,
            ),
            AppButton(
              PosKeys.delete,
              onPressed: busy
                  ? null
                  : () {
                      tenders.removeAt(index).dispose();
                      changeParent = null;
                      _dirty();
                    },
              variant: AppButtonVariant.outlined,
            ),
          ],
        ),
        const AppDivider(),
      ],
    );
  }
}
