// ignore_for_file: invalid_use_of_protected_member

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
    setState(() {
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
    if (busy) return;
    final revision = _revision;
    setState(() => busy = true);
    c.notice = null;
    c.changed();
    try {
      final result = await c.repo.rpc('pos_payment_preview', {
        'p_session': c.session,
        'p_currency': currency,
        'p_uuid': c.basket!.uuid,
        'p_tenders': this._tenders(),
        'p_change': this._change(),
      });
      if (mounted && revision == _revision) {
        setState(() => plan = result);
        final excess = -posDecimal(result['remaining']);
        // Exact same-currency cash overpayment can propose change immediately.
        // Foreign cash change stays an explicit choice and is validated by RPC.
        if (autoChange && excess > Decimal.zero && this._change() == null) {
          final parent = tenders.indexWhere(
            (t) =>
                t.method == 'CASH' &&
                account(t.account)['currency_id'] == currency &&
                posDecimal(posNumber(t.amount.text)) >= excess,
          );
          if (parent >= 0) {
            setState(() {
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
      c.report(e);
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (revision != _revision &&
            debounce?.isActive != true &&
            tenders.every((t) => t.amount.text.trim().isNotEmpty))
          this._dirty();
      }
    }
  }

  Future<void> _complete() async {
    if (busy || plan == null || !c.online) return;
    final remaining = posDecimal(plan!['remaining']);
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
      setState(() => busy = true);
      if (!await posConfirm(context, PosKeys.credit)) {
        if (mounted) setState(() => busy = false);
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
      'p_expected_total': plan!['total'],
      'p_expected_plan': plan!['plan'],
      'p_accept_credit': remaining > Decimal.zero,
    };
    setState(() => busy = true);
    await c.submit(request);
    if (!mounted) return;
    if (c.basket!.receipt != null || c.basket!.pending != null) {
      Navigator.pop(context);
    } else {
      // A definite rejection stays in the dialog, preserving tender input.
      setState(() {
        busy = false;
        plan = null;
      });
    }
  }

  Future<void> _remainingTender(int index) async {
    if (busy) return;
    final tender = tenders[index];
    setState(() => busy = true);
    try {
      final result = await c.repo.rpc('pos_remaining_tender', {
        'p_session': c.session,
        'p_uuid': c.basket!.uuid,
        'p_tenders': this._tenders(excluding: index),
        'p_account': tender.account,
        'p_method': tender.method,
      });
      if (!mounted) return;
      tender.amount.text = result['amount'].toString();
      this._dirty();
    } catch (e) {
      c.report(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
