part of 'pos_sale.dart';

extension _PosSalePayment on _PosSaleState {
  Future<void> _quickCash() => _preparePayment(exact: true);

  Future<void> _pay() => _preparePayment(exact: false);

  Future<void> _preparePayment({required bool exact}) async {
    if (modal || _preparingPayment || _payment != null || !c.canPay) return;
    final shift = c.shift!;
    final original = c.basket!;
    final visible = this._visibleTotal(original).amount;
    bool authorized() =>
        mounted &&
        !c.isClosed &&
        identical(c.shift, shift) &&
        c.access.state.snapshot?.userId == shift.cashierUserId &&
        c.allowed &&
        c.canPay;
    if (!authorized()) return;

    _updateUi(() => _preparingPayment = true);
    try {
      await c.scans.drained;
      if (!authorized() || !identical(c.basket, original)) return;
      await c.perform(c.save);
      final draft = c.draft;
      if (!authorized() || draft == null || c.notice != null) return;
      final saved = c.basket!;
      bool current() =>
          authorized() && identical(c.basket, saved) && identical(c.draft, draft);
      var accounts = <PosPaymentAccount>[];
      try {
        accounts = await c.repo.paymentAccounts(shift.id);
        if (!current()) return;
        if (!exact) {
          await _showPaymentDetails(draft, accounts);
          return;
        }
        final currency = saved.currency;
        final total = posDecimal(draft['total_amount']);
        if (total != visible) {
          if (!mounted) return;
          final accepted = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (context) => AlertDialog(
              title: const AppText(PosKeys.serverTotalChanged),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppText(PosKeys.estimated),
                  posMoney(c, Money(visible, currency)),
                  const AppText(PosKeys.total),
                  posMoney(c, Money(total, currency), large: true),
                ],
              ),
              actions: [
                AppButton(
                  PosKeys.cancel,
                  onPressed: () => Navigator.pop(context, false),
                  variant: AppButtonVariant.outlined,
                ),
                AppButton(
                  PosKeys.confirm,
                  onPressed: () => Navigator.pop(context, true),
                ),
              ],
            ),
          );
          if (!current()) return;
          if (accepted != true) {
            c.notice = PosKeys.serverTotalChanged;
            c.changed();
            await _showPaymentDetails(draft, accounts);
            return;
          }
        }
        final cash = accounts.where(
          (a) => a.accountType == 'CASH' && a.currencyId == currency,
        ).toList();
        if (cash.length != 1) {
          c.notice = cash.isEmpty
              ? PosKeys.cashAccountMissing
              : PosKeys.cashAccountAmbiguous;
          c.changed();
          await _showPaymentDetails(draft, accounts);
          return;
        }
        final tenders = <PosJson>[
          {
            'account_id': cash.single.accountId,
            'method': 'CASH',
            'amount': total.toString(),
          },
        ];
        final preview = await c.repo.paymentPreview(
          shift.id,
          currency,
          saved.uuid,
          tenders,
          null,
        );
        if (!current()) return;
        if (!preview.matchesExactCash(cash.single, total)) {
          c.notice = PosKeys.quickCashFailed;
          c.changed();
          await _showPaymentDetails(draft, accounts);
          return;
        }
        await c.submit({
          'p_session': shift.id,
          'p_uuid': saved.uuid,
          'p_header': saved.header,
          'p_items': saved.items,
          'p_tenders': tenders,
          'p_change': null,
          'p_expected_total': preview.total,
          'p_expected_plan': preview.plan.json,
          'p_accept_credit': false,
        });
        if (c.isClosed || !identical(c.shift, shift) ||
            c.basket?.uuid != saved.uuid || c.basket?.pending != null) {
          return;
        }
        final receipt = c.basket?.receipt;
        if (receipt?['status'] == 'POSTED' && c.notice == null) {
          c.lastReceipt = receipt;
          await c.newSale();
        } else if (mounted && c.notice != null && c.basket?.receipt == null) {
          await _showPaymentDetails(draft, accounts);
        }
      } catch (error) {
        if (!mounted || !identical(c.basket, saved) ||
            !identical(c.shift, shift)) return;
        c.report(error);
        await _showPaymentDetails(draft, accounts);
      }
    } finally {
      _updateUi(() => _preparingPayment = false);
      if (mounted && _payment == null) _focus();
    }
  }

  Future<void> _showPaymentDetails(
    PosJson draft,
    List<PosPaymentAccount> accounts,
  ) async {
    if (!mounted) return;
    if (_compact) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PosPayment(
          controller: c,
          accounts: accounts,
          draft: draft,
        ),
      );
    } else {
      _updateUi(() {
        _payment = PosPayment(
          controller: c,
          accounts: accounts,
          draft: draft,
          onDismiss: _dismissPayment,
        );
      });
    }
  }
}
