part of 'pos_payment.dart';

extension _PosPaymentLine on _PosPaymentState {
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
              this._dirty();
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
              this._dirty();
            }
          },
        ),
        AppMoneyInput.amount(
          controller: t.amount,
          amountLabel: PosKeys.amount,
          enabled: !busy,
          onAmountChanged: (_) => this._dirty(),
        ),
        Wrap(
          spacing: context.ui.spacing.sm,
          children: [
            AppButton(
              PosKeys.exact,
              onPressed: busy ? null : () => this._remainingTender(index),
              variant: AppButtonVariant.outlined,
            ),
            AppButton(
              PosKeys.delete,
              onPressed: busy
                  ? null
                  : () {
                      tenders.removeAt(index).dispose();
                      changeParent = null;
                      this._dirty();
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
