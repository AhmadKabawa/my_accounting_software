part of 'pos_controller.dart';

extension PosControllerCheckoutExtension on PosController {
  Future<void> save() async {
    await scans.drained;
    draft = null;
    draft = await repo.save(session!, basket!);
    basket = PosBasket.fromDraft(draft!);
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
    changed();
  }

  Future<void> hold() => perform(() async {
    if (basket?.pending != null || basket!.lines.isEmpty) return;
    await this.save();
    await newSale();
  });
  Future<void> submit(PosJson request) => perform(() async {
    if (!await network.isConnected) {
      online = false;
      notice = PosKeys.offline;
      return;
    }
    if (basket!.pending != null) return;
    basket = basket!.change(pending: request);
    await persist();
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
    if (pending == null) return;
    if (!await network.isConnected) {
      online = false;
      notice = PosKeys.offline;
      return;
    }
    await persist();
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
    if (receipt['status'] != 'POSTED')
      throw StateError('Invalid receipt state');
    basket = basket!.change(receipt: receipt, clearPending: true);
    _barcodeCache.clear();
    await persist();
    changed();
  }
}
