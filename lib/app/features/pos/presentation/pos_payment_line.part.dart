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
        Wrap(
          spacing: context.ui.spacing.xs,
          runSpacing: context.ui.spacing.xs,
          children: [
            for (final method in methods.entries)
              AppButton(
                method.value,
                onPressed: busy
                    ? null
                    : () {
                        t.method = method.key;
                        this._dirty();
                      },
                size: AppButtonSize.large,
                variant: t.method == method.key
                    ? AppButtonVariant.primary
                    : AppButtonVariant.outlined,
              ),
          ],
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
