part of 'pos_payment.dart';

extension _ExactPayment on _PosPaymentState {
  // Ambiguous or foreign accounts always require an explicit choice.
  List<PosPaymentAccount> get _exactAccounts {
    final result = <PosPaymentAccount>[];
    for (final type in ['CASH', 'BANK']) {
      final matches = widget.accounts.where(
        (a) => a.accountType == type && a.currencyId == currency,
      );
      if (matches.length == 1) result.add(matches.single);
    }
    return result;
  }

  bool get _exactReady {
    final quote = plan;
    if (quote == null ||
        quote.plan.change != null ||
        quote.plan.tenders.length != 1)
      return false;
    final line = quote.plan.tenders.single;
    final input = tenders.single;
    return line.accountId == input.account &&
        line.method == input.method &&
        line.currencyId == currency &&
        posDecimal(line.amount) == total &&
        posDecimal(quote.plan.paid) == total &&
        posDecimal(quote.total) == total &&
        posDecimal(quote.remaining) == Decimal.zero;
  }

  void _selectAccount(PosPaymentAccount next) {
    if (busy || quoting || next.accountId == tenders.single.account) return;
    _updateUi(() {
      plan = null;
      tenders.single
        ..account = next.accountId
        ..method = defaultMethod(next);
    });
    this._preview();
  }

  void _expand({bool credit = false}) {
    if (busy) return;
    _updateUi(() {
      exact = false;
      if (!credit)
        tenders.single.amount.selection = TextSelection(
          baseOffset: 0,
          extentOffset: tenders.single.amount.text.length,
        );
      if (credit) {
        tenders.removeLast().dispose();
        plan = null;
      }
    });
    if (credit) this._preview();
  }

  Widget _exactDialog(BuildContext context) {
    final current = tenders.single;
    final ready = !locked && c.canPay && _exactReady;
    final gap = context.ui.spacing.sm;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(
          LogicalKeyboardKey.enter,
          includeRepeats: false,
        ): () {
          if (ready && !scanInput) this._complete();
        },
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (!locked) Navigator.pop(context);
        },
      },
      child: Focus(
        autofocus: true,
        // A keyboard scanner terminates a barcode with Enter. Consume that
        // suffix instead of turning a stray scan into checkout confirmation.
        onKeyEvent: (_, event) {
          if (event is! KeyDownEvent) return KeyEventResult.ignored;
          if (event.logicalKey == LogicalKeyboardKey.enter ||
              event.logicalKey == LogicalKeyboardKey.numpadEnter) {
            if (!scanInput) return KeyEventResult.ignored;
            _updateUi(() => scanInput = false);
            return KeyEventResult.handled;
          }
          if (event.character?.trim().isNotEmpty == true) {
            _updateUi(() => scanInput = true);
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: AlertDialog(
          insetPadding: context.ui.padding.all(AppSpacing.sm),
          title: const AppText(PosKeys.pay, type: AppTextType.titleLarge),
          content: SizedBox(
            width: AppComponentSize.detailsPanelWidth.of(context),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const AppText(PosKeys.total),
                      posMoney(c, Money(total, currency), large: true),
                    ],
                  ),
                  if (c.basket!.customerName case final String name)
                    AppText.raw(name),
                  SizedBox(height: gap),
                  Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final a in _exactAccounts)
                        AppButton(
                          posMethodKey(defaultMethod(a)),
                          variant: current.account == a.accountId
                              ? AppButtonVariant.secondary
                              : AppButtonVariant.outlined,
                          onPressed: busy || quoting
                              ? null
                              : () => _selectAccount(a),
                        ),
                    ],
                  ),
                  SizedBox(height: gap),
                  AppText.raw(
                    account(current.account).accountName,
                    type: AppTextType.bodySmall,
                  ),
                  SizedBox(height: gap),
                  const AppDivider(),
                  Wrap(
                    spacing: gap,
                    children: [
                      AppButton(
                        PosCounterKeys.split,
                        variant: AppButtonVariant.text,
                        onPressed: busy || quoting ? null : _expand,
                      ),
                      if (c.basket!.customerId != null)
                        AppButton(
                          PosCounterKeys.onCredit,
                          variant: AppButtonVariant.text,
                          onPressed: busy || quoting
                              ? null
                              : () => _expand(credit: true),
                        ),
                    ],
                  ),
                  _printSettings(context),
                  if (scanInput) const AppText(PosCounterKeys.checkScan),
                  if (busy || quoting)
                    const Center(child: AppLoadingIndicator()),
                  if (!busy && plan != null && !_exactReady)
                    const AppText(PosKeys.quoteChanged),
                  if (!locked && !quoting && !ready)
                    AppButton(
                      PosKeys.retry,
                      onPressed: c.online ? _preview : c.checkNetwork,
                    ),
                  PosNotice(controller: c),
                ],
              ),
            ),
          ),
          actions: [
            AppButton(
              PosKeys.cancel,
              variant: AppButtonVariant.outlined,
              onPressed: locked ? null : () => Navigator.pop(context),
            ),
            PosAction(
              current.method == 'CASH'
                  ? PosCounterKeys.exactCash
                  : PosCounterKeys.exactCard,
              primary: true,
              large: true,
              onPressed: ready ? _complete : null,
            ),
          ],
        ),
      ),
    );
  }
}
