part of 'pos_controller.dart';

extension PosControllerCheckoutExtension on PosController {
  Future<void> save() async {
    await scans.drained;
    final source = basket!;
    final activeShift = shift!;
    draft = null;
    if (_floorOrders.containsKey(source.uuid)) {
      await _verifyFloorSale(source);
    }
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
    await save();
    await newSale();
  });

  Future<void> submitPayment({
    required PosBasket sale,
    required PosPaymentPreview preview,
    required List<PosJson> tenders,
    PosJson? change,
    String? dueDate,
  }) async {
    if (!identical(sale, basket) || !canPay || !allowed) return;
    await submit({
      'p_session': session,
      'p_uuid': sale.uuid,
      'p_header': {
        ...sale.header,
        'due_date': ?dueDate,
      },
      'p_items': sale.items,
      'p_tenders': tenders,
      'p_change': change,
      'p_expected_total': preview.total,
      'p_expected_plan': preview.plan.json,
      'p_accept_credit': dueDate != null,
    }, startNextSale: true, expectedSale: sale);
  }

  Future<void> submit(
    PosJson request, {
    bool startNextSale = false,
    PosBasket? expectedSale,
  }) => perform(() async {
    if (!await network.isConnected) {
      online = false;
      notice = PosKeys.offline;
      return;
    }
    if (isClosed || (expectedSale != null && !identical(basket, expectedSale))) {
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
    if (_floorOrders.containsKey(basket!.uuid)) {
      await _verifyFloorSale(basket!);
      if (!can('sales.post') || !can('finance.payments')) {
        throw const PermissionFailure();
      }
    }
    basket = basket!.change(pending: request);
    await persist();
    final recovery = PosCheckoutRecovery(
      status: repo.status,
      submit: repo.checkout,
    );
    try {
      await _acceptReceipt(await recovery.first(request), startNextSale);
    } on PosCheckoutRejected catch (e) {
      basket = basket!.change(clearPending: true);
      await persist();
      report(e.failure);
    } catch (e) {
      _markCheckoutUncertain(e);
    }
  });

  Future<void> recover({bool startNextSale = false}) => perform(() async {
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
      await _acceptReceipt(await recovery.retry(pending), startNextSale);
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

  Future<void> _acceptReceipt(PosJson receipt, bool startNextSale) async {
    final posted = basket!;
    if (receipt['status'] != 'POSTED' ||
        (receipt['uuid'] != null && receipt['uuid'] != posted.uuid)) {
      throw StateError('Invalid receipt state');
    }
    _barcodeCache.clear();
    if (!startNextSale) {
      basket = posted.change(receipt: receipt, clearPending: true);
      await persist();
      changed();
      return;
    }

    // Keep pending recoverable until one durable write replaces the active
    // tab and retains the receipt. Other tabs keep their original identities.
    final activeShift = shift!;
    _requireShiftScope(activeShift);
    final fresh = PosBasket(
      uuid: posUuid(),
      listId: posted.listId,
      currency: posted.currency,
    );
    final tabs = List<PosBasket>.of(basketTabs);
    tabs[activeBasketTab] = fresh;
    final snapshot = PosBasketSnapshot(
      tabs,
      activeBasketTab,
      floorOrders: Map.of(_floorOrders)..remove(posted.uuid),
      lastReceipt: Map<String, dynamic>.unmodifiable(receipt),
    );
    await _persistSnapshot(_storageKeyFor(activeShift.id), snapshot);
    if (isClosed || !identical(shift, activeShift) || !identical(basket, posted)) {
      return;
    }
    _requireShiftScope(activeShift);
    _floorOrders.remove(posted.uuid);
    _floorClaims.remove(posted.uuid);
    lastReceipt = snapshot.lastReceipt;
    basket = fresh;
    _saveActiveTab();
    draft = null;
    removed = null;
    customerContext = null;
    changed();
  }
}
