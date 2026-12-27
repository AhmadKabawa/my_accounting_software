part of 'pos_payment.dart';

extension _PosPaymentLine on _PosPaymentState {
  Widget _line(int index) {
    final t = tenders[index];
    final a = account(t.account);
    final methods = a.accountType == 'CASH'
        ? {'CASH': PosKeys.cash}
        : {
            'CARD': PosKeys.card,
            'BANK_TRANSFER': PosKeys.transfer,
            'E_WALLET': PosKeys.wallet,
          };
    final accountField = PosPicker<int>(
      label: PosKeys.account,
      selected: t.account,
      enabled: !busy,
      options: prioritizedAccounts
          .map(
            (a) => AppEntityOption(
              value: a.accountId,
              label: '${a.accountName} · ${posCurrencyName(c, a.currencyId)}',
            ),
          )
          .toList(),
      onChanged: (id) {
        if (id != null) {
          if (account(id).currencyId != account(t.account).currencyId) {
            // A tender amount is denominated in its account's currency.
            // Never reuse the same nominal amount after a currency switch.
            t.amount.clear();
          }
          t.account = id;
          t.method = defaultMethod(account(id));
          changeParent = null;
          this._dirty();
        }
      },
    );
    final methodButtons = Wrap(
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
    );
    final amountField = Focus(
      onFocusChange: (focused) {
        if (focused) _updateUi(() => activeTender = index);
      },
      child: AppMoneyInput.amount(
        controller: t.amount,
        amountLabel: PosKeys.amount,
        enabled: !busy,
        onAmountChanged: (_) => this._dirty(),
      ),
    );
    final actions = Wrap(
      spacing: context.ui.spacing.sm,
      runSpacing: context.ui.spacing.xs,
      children: [
        AppButton(
          PosKeys.delete,
          icon: AppIcons.delete,
          onPressed: busy
              ? null
              : () {
                  final removed = tenders.removeAt(index);
                  WidgetsBinding.instance.addPostFrameCallback(
                    (_) => removed.dispose(),
                  );
                  activeTender = 0;
                  changeParent = null;
                  this._dirty();
                },
          variant: AppButtonVariant.outlined,
          size: AppButtonSize.large,
        ),
      ],
    );

    return AppCard(
      padding: AppSpacing.sm,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 700;
          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      accountField,
                      SizedBox(height: context.ui.spacing.sm),
                      methodButtons,
                    ],
                  ),
                ),
                SizedBox(width: context.ui.spacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      amountField,
                      SizedBox(height: context.ui.spacing.sm),
                      actions,
                    ],
                  ),
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              accountField,
              SizedBox(height: context.ui.spacing.sm),
              methodButtons,
              SizedBox(height: context.ui.spacing.sm),
              amountField,
              SizedBox(height: context.ui.spacing.sm),
              actions,
            ],
          );
        },
      ),
    );
  }
}
