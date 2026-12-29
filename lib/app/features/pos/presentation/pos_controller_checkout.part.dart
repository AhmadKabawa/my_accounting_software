part of 'pos_controller.dart';

extension PosControllerCheckoutExtension on PosController {
  Future<void> save() async {
    await scans.drained;
    draft = null;
    if (!inScope || basket?.pending != null || basket?.receipt != null) return;
    final before = basket!;
    final result = await repo.save(session!, before);
    final saved = PosBasket.fromDraft(result);
    if (!identical(before, basket) || saved.uuid != before.uuid || !inScope)
      throw StateError('Basket changed');
    basket = saved;
    if (basket!.customerId != null) {
      try {
        customerContext = await repo.customerContext(
          session!,
          basket!.customerId!,
          basket!.currency,
        );
      } catch (_) {
        customerContext = null;
      }
    }
    await persist();
    draft = result;
    changed();
  }

  Future<void> hold() => perform(() async {
    if (basket?.pending != null || basket!.lines.isEmpty) return;
    await this.save();
    if (draft != null) await newSale();
  });
  Future<void> submit(PosJson request) => perform(() async {
    if (!await network.isConnected) {
      online = false;
      notice = PosKeys.offline;
      return;
    }
    if (!inScope ||
        !can('sales.post') ||
        !can('finance.payments') ||
        basket!.pending != null ||
        basket!.receipt != null ||
        request['p_uuid'] != basket!.uuid ||
        request['p_session'] != session)
      return;
    basket = basket!.change(pending: request);
    await persist();
    if (!inScope) return;
    final recovery = PosCheckoutRecovery(
      status: repo.status,
      submit: repo.checkout,
    );
    try {
      await this._acceptReceipt(await recovery.first(request));
    } on PosCheckoutRejected catch (e) {
      basket = basket!.change(clearPending: true);
      await persist();
      report(e.failure);
    } catch (e) {
      _markCheckoutUncertain(e);
    }
  });
  Future<void> recover() => perform(() async {
    final pending = basket!.pending;
    if (pending == null ||
        !inScope ||
        pending['p_session'] != session ||
        pending['p_uuid'] != basket!.uuid)
      return;
    if (!await network.isConnected) {
      online = false;
      notice = PosKeys.offline;
      return;
    }
    await persist();
    if (!inScope) return;
    final recovery = PosCheckoutRecovery(
      status: repo.status,
      submit: repo.checkout,
    );
    try {
      await this._acceptReceipt(await recovery.retry(pending));
    } on PosCheckoutRejected catch (e) {
      basket = basket!.change(clearPending: true);
      await persist();
      report(e.failure);
    } catch (e) {
      _markCheckoutUncertain(e);
    }
  });

  void _markCheckoutUncertain(Object error) {
    if (error is NetworkFailure) online = false;
    notice = PosKeys.uncertain;
  }

  Future<void> _acceptReceipt(PosJson receipt) async {
    if (receipt['status'] != 'POSTED' ||
        (receipt['uuid'] != null && receipt['uuid'] != basket!.uuid))
      throw StateError('Invalid receipt state');
    lastReceipt = receipt;
    basket = basket!.change(receipt: receipt, clearPending: true);
    _barcodeCache.clear();
    await persist();
    changed();
  }
}
