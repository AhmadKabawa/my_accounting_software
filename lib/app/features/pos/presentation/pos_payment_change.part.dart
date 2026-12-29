part of 'pos_payment.dart';

extension _PosPaymentChange on _PosPaymentState {
  void _resetChange() {
    change.clear();
    changeParent = changeAccount = null;
    editChange = false;
    autoChange = true;
    if (activeTender < 0) activeTender = 0;
  }

  void _tenderChanged() {
    if (!editChange) _resetChange();
    _dirty();
  }

  Widget _changeEditor(BuildContext context) {
    final cash = prioritizedAccounts.where((a) => a.accountType == 'CASH');
    final parents = [
      for (var i = 0; i < tenders.length; i++)
        if (tenders[i].method == 'CASH') i,
    ];
    if (cash.isEmpty || parents.isEmpty) return const SizedBox.shrink();
    final gap = context.ui.spacing.sm;
    final excess = plan != null && posDecimal(plan!.remaining).sign < 0;
    final visible = editChange || excess;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!visible && changeAccount != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              PosCounterKeys.changeEdit,
              icon: AppIcons.expand,
              size: AppButtonSize.small,
              variant: AppButtonVariant.text,
              onPressed: busy ? null : () => _updateUi(() => editChange = true),
            ),
          ),
        if (visible)
          AppCard(
            padding: AppSpacing.sm,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: AppText(
                        PosCounterKeys.changeDue,
                        type: AppTextType.titleSmall,
                      ),
                    ),
                    if (!excess)
                      AppIconButton(
                        AppIcons.close,
                        tooltipKey: PosKeys.cancel,
                        onPressed: busy
                            ? null
                            : () {
                                _resetChange();
                                _dirty();
                              },
                      ),
                  ],
                ),
                PosPicker<int>(
                  label: PosCounterKeys.changeDrawer,
                  selected: changeAccount,
                  clearable: true,
                  options: cash
                      .map(
                        (a) => AppEntityOption(
                          value: a.accountId,
                          label:
                              '${a.accountName} · ${posCurrencyName(c, a.currencyId)}',
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v == null) {
                      _resetChange();
                    } else {
                      if (changeAccount != v) change.clear();
                      editChange = true;
                      autoChange = false;
                      changeAccount = v;
                      changeParent ??= parents.first;
                    }
                    _dirty();
                  },
                  enabled: !busy,
                ),
                if (changeAccount != null) ...[
                  if (parents.length > 1) ...[
                    SizedBox(height: gap),
                    PosPicker<int>(
                      label: PosCounterKeys.changeSource,
                      selected: changeParent,
                      options: [
                        for (final i in parents)
                          AppEntityOption(
                            value: i,
                            label:
                                '${i + 1} · ${account(tenders[i].account).accountName}',
                          ),
                      ],
                      onChanged: (v) {
                        changeParent = v;
                        _dirty();
                      },
                      enabled: !busy,
                    ),
                  ],
                  SizedBox(height: gap),
                  Focus(
                    onFocusChange: (focused) {
                      if (focused) _updateUi(() => activeTender = -1);
                    },
                    child: AppMoneyInput.amount(
                      controller: change,
                      amountLabel: PosKeys.change,
                      onAmountChanged: (_) => _dirty(),
                      enabled: !busy,
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
