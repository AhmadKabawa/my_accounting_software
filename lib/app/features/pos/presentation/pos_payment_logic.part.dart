part of 'pos_payment.dart';

extension _PosPaymentLogic on _PosPaymentState {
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
    _updateUi(() {
      _revision++;
      plan = null;
    });
    debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted &&
          !busy &&
          tenders.every((t) => t.amount.text.trim().isNotEmpty))
        this._preview();
    });
  }

  Future<void> _preview() async {
    if (busy || quoting) return;
    final revision = _revision;
    _updateUi(() {
      quoting = true;
      plan = null;
    });
    c.notice = null;
    c.changed();
    try {
      final result = await c.repo.paymentPreview(
        c.session!,
        currency,
        c.basket!.uuid,
        this._tenders(),
        this._change(),
      );
      if (mounted && revision == _revision) {
        _updateUi(() => plan = result);
        final excess = -posDecimal(result.remaining);
        // Exact same-currency cash overpayment can propose change immediately.
        // Foreign cash change stays an explicit choice and is validated by RPC.
        if (!exact &&
            autoChange &&
            excess > Decimal.zero &&
            this._change() == null) {
          final parent = tenders.indexWhere(
            (t) =>
                t.method == 'CASH' &&
                account(t.account).currencyId == currency &&
                posDecimal(posNumber(t.amount.text)) >= excess,
          );
          if (parent >= 0) {
            _updateUi(() {
              changeParent = parent;
              changeAccount = tenders[parent].account;
              change.text = excess.toString();
              autoChange = false;
            });
            this._dirty();
          }
        }
      }
    } catch (e) {
      if (mounted && revision == _revision) c.report(e);
    } finally {
      if (mounted) {
        _updateUi(() => quoting = false);
        if (revision != _revision &&
            debounce?.isActive != true &&
            tenders.every((t) => t.amount.text.trim().isNotEmpty))
          this._dirty();
      }
    }
  }

  Future<void> _remainingTender(int index) async {
    if (busy) return;
    final tender = tenders[index];
    debounce?.cancel();
    _revision++;
    _updateUi(() => busy = true);
    try {
      final result = await c.repo.remainingTender(
        c.session!,
        c.basket!.uuid,
        this._tenders(excluding: index),
        tender.account,
        tender.method,
      );
      if (!mounted) return;
      tender.amount.text = result.amount;
      _tenderChanged();
    } catch (e) {
      c.report(e);
    } finally {
      if (mounted) _updateUi(() => busy = false);
    }
  }
}
