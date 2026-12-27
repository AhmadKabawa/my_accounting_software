// ignore_for_file: invalid_use_of_protected_member

part of 'pos_payment.dart';

extension _PosPaymentView on _PosPaymentState {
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
          if (canConfirm) this._complete();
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
                  for (final child in <Widget>[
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
                  for (var i = 0; i < tenders.length; i++) this._line(i),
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
                            this._dirty();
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
                        this._dirty();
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
                          this._dirty();
                        },
                        enabled: !busy,
                      ),
                      AppMoneyInput.amount(
                        controller: change,
                        amountLabel: PosKeys.change,
                        onAmountChanged: (_) => this._dirty(),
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
                  ]) ...[
                    child,
                    SizedBox(height: context.ui.spacing.sm),
                  ],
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
              onPressed: busy ? null : this._preview,
              variant: AppButtonVariant.outlined,
            ),
            PosAction(
              PosKeys.finish,
              primary: true,
              large: true,
              onPressed: canConfirm ? this._complete : null,
            ),
          ],
        ),
      ),
    );
  }
}
