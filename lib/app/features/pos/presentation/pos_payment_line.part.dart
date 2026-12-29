part of 'pos_payment.dart';

extension _PosPaymentLine on _PosPaymentState {
  void _selectMethod(int index, String method, int id) {
    final t = tenders[index];
    if (account(id).currencyId != account(t.account).currencyId) {
      t.amount.clear();
    }
    t.account = id;
    t.method = method;
    _resetChange();
    _dirty();
  }

  void _removeTender(int index) {
    final removed = tenders.removeAt(index);
    WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
    activeTender = tenders.isEmpty ? 0 : tenders.length - 1;
    _resetChange();
    _dirty();
  }

  void _addTender() {
    final fill = plan != null && posDecimal(plan!.remaining).sign > 0;
    final a = nextAccount;
    tenders.add(_Tender(a.accountId, defaultMethod(a), ''));
    activeTender = tenders.length - 1;
    _resetChange();
    _dirty();
    if (fill &&
        tenders.take(activeTender).every((t) => t.amount.text.isNotEmpty)) {
      _remainingTender(activeTender);
    }
  }

  Widget _line(int index) {
    final gap = context.ui.spacing.sm;
    final t = tenders[index];
    final a = account(t.account);
    final selected =
        activeTender == index || (activeTender < 0 && changeParent == index);
    final label = PosCounterKeys.tender.tr(
      context: context,
      namedArgs: {'number': '${index + 1}'},
    );
    final methods = <String, PosPaymentAccount>{};
    for (final type in ['CASH', 'BANK']) {
      final target = a.accountType == type
          ? a
          : prioritizedAccounts.where((v) => v.accountType == type).firstOrNull;
      if (target == null) continue;
      for (final key
          in type == 'CASH'
              ? ['CASH']
              : ['CARD', 'BANK_TRANSFER', 'E_WALLET']) {
        methods[key] = target;
      }
    }
    final amount = Decimal.tryParse(posNumber(t.amount.text));
    return AppCard(
      key: ObjectKey(t),
      padding: AppSpacing.sm,
      selected: selected && tenders.length > 1,
      onTap: busy || selected
          ? null
          : () => _updateUi(() => activeTender = index),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: AppText.raw(
                  selected
                      ? label
                      : '$label · ${posMethodKey(t.method).tr(context: context)} · ${a.accountName}',
                  type: AppTextType.titleSmall,
                ),
              ),
              if (!selected && amount != null)
                Flexible(child: posMoney(c, Money(amount, a.currencyId))),
              if (!selected)
                AppIconButton(
                  AppIcons.expand,
                  tooltipKey: PosKeys.select,
                  onPressed: busy
                      ? null
                      : () => _updateUi(() => activeTender = index),
                  size: AppButtonSize.small,
                ),
              if (tenders.length > 1 || c.basket!.customerId != null)
                AppIconButton(
                  AppIcons.delete,
                  tooltipKey: PosKeys.delete,
                  onPressed: busy ? null : () => _removeTender(index),
                  size: AppButtonSize.small,
                ),
            ],
          ),
          if (selected) ...[
            SizedBox(height: gap),
            Wrap(
              spacing: context.ui.spacing.xs,
              runSpacing: context.ui.spacing.xs,
              children: [
                for (final entry in methods.entries)
                  AppButton(
                    posMethodKey(entry.key),
                    size: AppButtonSize.small,
                    variant: t.method == entry.key
                        ? AppButtonVariant.primary
                        : AppButtonVariant.outlined,
                    onPressed: busy
                        ? null
                        : () => _selectMethod(
                            index,
                            entry.key,
                            entry.value.accountId,
                          ),
                  ),
              ],
            ),
            SizedBox(height: gap),
            PosPicker<int>(
              label: PosKeys.account,
              selected: t.account,
              enabled: !busy,
              options: prioritizedAccounts
                  .map(
                    (v) => AppEntityOption(
                      value: v.accountId,
                      label:
                          '${v.accountName} · ${posCurrencyName(c, v.currencyId)}',
                    ),
                  )
                  .toList(),
              onChanged: (id) {
                if (id != null)
                  _selectMethod(
                    index,
                    a.accountType == account(id).accountType
                        ? t.method
                        : defaultMethod(account(id)),
                    id,
                  );
              },
            ),
            SizedBox(height: gap),
            Row(
              children: [
                Expanded(
                  child: Focus(
                    onFocusChange: (focused) {
                      if (focused) _updateUi(() => activeTender = index);
                    },
                    child: AppMoneyInput.amount(
                      controller: t.amount,
                      amountLabel: PosCounterKeys.received,
                      enabled: !busy,
                      onAmountChanged: (_) => _tenderChanged(),
                    ),
                  ),
                ),
                SizedBox(width: gap),
                AppText.raw(
                  posCurrencyName(c, a.currencyId),
                  type: AppTextType.titleSmall,
                ),
              ],
            ),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                AppButton(
                  PosCounterKeys.payRest,
                  variant: AppButtonVariant.text,
                  size: AppButtonSize.small,
                  onPressed: busy ? null : () => _remainingTender(index),
                ),
                AppButton(
                  PosCounterKeys.keypad,
                  icon: AppIcons.gridView,
                  variant: showKeypad
                      ? AppButtonVariant.secondary
                      : AppButtonVariant.text,
                  size: AppButtonSize.small,
                  onPressed: () => _updateUi(() {
                    activeTender = index;
                    showKeypad = !showKeypad;
                  }),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
