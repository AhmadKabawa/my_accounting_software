part of 'pos_controller.dart';

extension PosControllerCheckoutExtension on PosController {
  Future<void> save() async {
    await scans.drained;
    final source = basket!;
    final activeShift = shift!;
    draft = null;
    final result = await repo.save(activeShift.id, source);
    if (isClosed || !identical(basket, source) || !identical(shift, activeShift)) {
      throw const ServerFailure();
    }
    _requireShiftScope(activeShift);
    final saved = PosBasket.fromDraft(result);
    if (saved.uuid != source.uuid || saved.currency != source.currency) {
      throw const ServerFailure();
    }
    draft = result;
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
    final activeShift = shift!;
    _requireShiftScope(activeShift);
    if (basket?.pending != null || basket?.receipt != null ||
        request['p_uuid'] != basket?.uuid || request['p_session'] != session) {
      return;
    }
    if (!allowed || !can('sales.create') || !can('sales.post') ||
        !can('finance.payments') || activeShift.cashierUserId != _user) {
      throw const PermissionFailure();
    }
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
