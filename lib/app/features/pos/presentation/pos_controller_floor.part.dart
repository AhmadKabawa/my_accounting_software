part of 'pos_controller.dart';

extension PosFloorController on PosController {
  bool get floorAllowed {
    final current = shift;
    return !isClosed &&
        !floorScopeLost &&
        portal != null &&
        current != null &&
        current.status == 'OPEN' &&
        access.state.isReady &&
        current.cashierUserId == _user &&
        access.state.snapshot?.userId == _user &&
        current.branchId == access.state.selectedBranchId &&
        allowed &&
        can('sales.create');
  }

  bool get floorReady =>
      floorAllowed && editable && !basketTabs.any((tab) => tab.pending != null);

  PosPortalClaim? get floorClaim => _floorClaims[basket?.uuid];

  void _requireFloor(PosShiftSession? current) {
    if (!floorAllowed || !identical(current, shift)) {
      throw const PermissionFailure(messageKey: PosFloorKeys.scope);
    }
  }

  Never _raiseFloor(Failure failure) {
    if (failure is! PosPortalFailure) throw failure;
    final AppKey key = switch (failure.reason) {
      PosPortalReason.noOpenSession ||
      PosPortalReason.branchMismatch => PosFloorKeys.scope,
      PosPortalReason.priceListNotAllowed => PosFloorKeys.listDenied,
      PosPortalReason.reasonRequired => PosFloorKeys.invalidReason,
      PosPortalReason.saleUuidInUse => PosFloorKeys.collision,
      PosPortalReason.unknown => PosKeys.error,
      _ => PosFloorKeys.outdated,
    };
    if (key == PosFloorKeys.scope) {
      floorScopeLost = true;
      notice = key;
      changed();
    }
    throw ValidationFailure(messageKey: key);
  }

  Future<PosPortalInbox> floorInbox(PosPortalInboxQuery query) async {
    final current = shift;
    _requireFloor(current);
    final result = await portal!.inbox(current!.branchId, current.id, query);
    _requireFloor(current);
    return result.fold(_raiseFloor, (page) => page);
  }

  Future<void> _verifyFloorRow(String uuid, int number, String? sale) async {
    var query = PosPortalInboxQuery(search: number.toString(), limit: 60);
    while (query.offset <= 10000) {
      final result = await floorInbox(query);
      final row = result.items.where((row) => row.uuid == uuid).firstOrNull;
      if (row != null) {
        if (sale == null
            ? row.status == PosPortalCartStatus.sent
            : row.status == PosPortalCartStatus.claimed &&
                  row.claimedByMe &&
                  row.claimedSaleUuid == sale)
          return;
        break;
      }
      if (!result.hasMore || result.items.isEmpty) break;
      query = query.withPage(query.page + 1);
    }
    throw const ValidationFailure(messageKey: PosFloorKeys.outdated);
  }

  Future<void> _verifyFloorSale(PosBasket sale) async {
    final link = _floorOrders[sale.uuid]!;
    await _verifyFloorRow(link.$1, link.$2, sale.uuid);
    if (!identical(basket, sale)) throw const PermissionFailure();
  }

  Future<bool> _floorAction(Future<void> Function() task) async {
    if (!floorReady) return false;
    final current = shift;
    var ok = false;
    await perform(() async {
      await scans.drained;
      _requireFloor(current);
      if (basket?.pending != null ||
          basketTabs.any((tab) => tab.pending != null))
        return;
      await task();
      ok = true;
    });
    return ok;
  }

  Future<bool> openFloorOrder(
    PosPortalInboxRow row,
    Future<bool> Function(PosPortalClaim, Map<int, PosVariant>) review,
  ) => _floorAction(() async {
    final current = shift!;
    final source = basket!;
    final restore = row.status == PosPortalCartStatus.claimed;
    final linked = row.claimedSaleUuid;
    if (restore
        ? (!row.claimedByMe || linked == null)
        : (row.status != PosPortalCartStatus.sent || linked != null)) {
      throw const ValidationFailure(messageKey: PosFloorKeys.outdated);
    }
    await _verifyFloorRow(row.uuid, row.orderNo, linked);
    final index = basketTabs.indexWhere((tab) => tab.uuid == linked);
    final previous = _floorAttempts[row.uuid];
    final sale = index >= 0
        ? basketTabs[index]
        : previous != null && (linked == null || linked == previous.uuid)
        ? previous
        : PosBasket(
            uuid: linked ?? posUuid(),
            listId: source.listId,
            currency: source.currency,
          );
    if (sale.receipt != null ||
        (!restore && basketTabs.any((tab) => tab.uuid == sale.uuid))) {
      throw const ValidationFailure(messageKey: PosFloorKeys.collision);
    }
    _floorAttempts[row.uuid] = sale;
    var claim = restore ? _floorClaims[sale.uuid] : null;
    if (claim == null || claim.uuid != row.uuid) {
      final response = await portal!.claim(
        sessionId: current.id,
        uuid: row.uuid,
        saleUuid: sale.uuid,
        priceListId: sale.listId,
      );
      _requireFloor(current);
      claim = response.fold<PosPortalClaim>((failure) {
        if (failure is PosPortalFailure) _floorAttempts.remove(row.uuid);
        _raiseFloor(failure);
      }, (value) => value);
      if (claim.uuid != row.uuid || claim.items.isEmpty)
        throw const ServerFailure();
      _floorClaims[sale.uuid] = claim;
    }
    final variants = await _floorVariants(current, sale, claim);
    _requireFloor(current);
    if (!identical(basket, source)) throw const PermissionFailure();
    final accepted = await review(claim, variants);
    if (!accepted) return;
    _requireFloor(current);
    if (index < 0 &&
        claim.items.any((line) => !variants.containsKey(line.variantId))) {
      throw const ValidationFailure(messageKey: PosFloorKeys.incomplete);
    }
    await _verifyFloorRow(row.uuid, row.orderNo, sale.uuid);
    if (!identical(basket, source)) throw const PermissionFailure();
    _saveActiveTab();
    final tabs = List.of(basketTabs);
    if (index < 0) {
      tabs.add(
        sale.change(
          customerId: claim.customerId,
          customerName: claim.customerName,
          lines: [
            for (final line in claim.items)
              PosLine(
                variant: variants[line.variantId]!,
                quantity: line.quantity,
                discount: Decimal.zero,
              ),
          ],
        ),
      );
    }
    _floorOrders[sale.uuid] = (row.uuid, row.orderNo);
    await _commitTabs(
      tabs,
      index < 0 ? tabs.length - 1 : index,
      changingBasket: true,
    );
    _floorAttempts.remove(row.uuid);
  });

  Future<Map<int, PosVariant>> _floorVariants(
    PosShiftSession current,
    PosBasket sale,
    PosPortalClaim claim,
  ) async {
    final found = <int, PosVariant>{};
    for (final product in claim.items.map((line) => line.productId).toSet()) {
      final wanted = claim.items
          .where((line) => line.productId == product)
          .map((line) => line.variantId)
          .toSet();
      for (var offset = 0; wanted.isNotEmpty; offset += 60) {
        if (offset > 10000)
          throw const ValidationFailure(messageKey: PosFloorKeys.incomplete);
        _requireFloor(current);
        final rows = await repo.catalog(
          current.id,
          sale.listId,
          '',
          available: false,
          offset: offset,
          product: product,
          invoiceCurrency: sale.currency,
        );
        _requireFloor(current);
        for (final v in rows) {
          if (v.productId == product &&
              wanted.remove(v.id) &&
              v.price != null &&
              v.currency == sale.currency)
            found[v.id] = v;
        }
        if (rows.length < 60) break;
      }
    }
    return found;
  }

  Future<bool> relinquishFloorOrder(PosPortalInboxRow row, {String? reason}) =>
      _floorAction(() async {
        final current = shift!;
        final sale = row.claimedSaleUuid;
        if (row.status != PosPortalCartStatus.claimed ||
            !row.claimedByMe ||
            sale == null) {
          throw const ValidationFailure(messageKey: PosFloorKeys.outdated);
        }
        if (reason != null &&
            (reason.trim().isEmpty || reason.trim().runes.length > 300)) {
          throw const ValidationFailure(messageKey: PosFloorKeys.invalidReason);
        }
        await _verifyFloorRow(row.uuid, row.orderNo, sale);
        _floorOrders[sale] = (row.uuid, row.orderNo);
        await persist();
        _requireFloor(current);
        final response = reason == null
            ? await portal!.release(current.id, row.uuid)
            : await portal!.returnCart(current.id, row.uuid, reason.trim());
        _requireFloor(current);
        response.fold(_raiseFloor, (_) {});
        _floorAttempts.remove(row.uuid);
        _floorClaims.remove(sale);
        final tabs = basketTabs.where((tab) => tab.uuid != sale).toList();
        if (tabs.length == basketTabs.length) return;
        final active = basket!;
        if (tabs.isEmpty)
          tabs.add(
            PosBasket(
              uuid: posUuid(),
              listId: active.listId,
              currency: active.currency,
            ),
          );
        final index = tabs.indexWhere((tab) => tab.uuid == active.uuid);
        await _commitTabs(
          tabs,
          index < 0 ? 0 : index,
          changingBasket: index < 0,
        );
      });
}
