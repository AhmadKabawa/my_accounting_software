part of 'pos_payment.dart';

extension _PosPaymentCheckout on _PosPaymentState {
  Future<void> _complete() async {
    if (locked || plan == null || !c.canPay || (exact && !_exactReady)) return;
    if (widget.draft['uuid'] != null && widget.draft['uuid'] != c.basket!.uuid)
      return;
    debounce?.cancel();
    final remaining = posDecimal(plan!.remaining);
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
      _updateUi(() => busy = true);
      if (!await posConfirm(context, PosKeys.credit)) {
        if (mounted) _updateUi(() => busy = false);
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
      'p_tenders': this._tenders(),
      'p_change': this._change(),
      'p_expected_total': plan!.total,
      'p_expected_plan': plan!.plan.json,
      'p_accept_credit': remaining > Decimal.zero,
    };
    _updateUi(() => busy = true);
    c.printIntent = (
      uuid: c.basket!.uuid,
      enabled: printing,
      width: width,
      gift: gift,
    );
    await c.submit(request);
    if (!mounted) return;
    if (c.basket!.receipt != null || c.basket!.pending != null) {
      Navigator.pop(context);
      return;
    }

    exact = false;
    final failureKey = c.notice;
    if (failureKey == ErpErrorKeys.priceMismatch ||
        failureKey == ErpErrorKeys.invalidState) {
      if (failureKey == ErpErrorKeys.priceMismatch) {
        final previousTotal = currentDraft['total_amount'];
        await c.refreshPrices();
        if (!mounted) return;
        final refreshed = c.draft;
        if (refreshed == null) {
          _updateUi(() {
            busy = false;
            plan = null;
          });
          return;
        }
        final accepted = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const AppText(PosKeys.priceChanged),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppText(PosKeys.oldPrice),
                posMoney(c, Money.fromRaw(previousTotal, currency)),
                const AppText(PosKeys.newPrice),
                posMoney(c, Money.fromRaw(refreshed['total_amount'], currency)),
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
        if (!mounted) return;
        if (accepted != true) {
          _updateUi(() {
            busy = false;
            plan = null;
          });
          return;
        }
      }
      _updateUi(() {
        busy = false;
        plan = null;
      });
      await this._preview();
      if (mounted && plan != null) {
        c.notice = PosKeys.quoteChanged;
        c.changed();
      }
      return;
    }

    // A definite rejection stays in the dialog, preserving tender input.
    _updateUi(() {
      busy = false;
      plan = null;
    });
  }
}
