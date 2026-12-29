part of 'pos_controller.dart';

extension PosControllerBasketExtension on PosController {
  Future<void> replaceVariant(int index, PosVariant variant) async {
    if (!editable || variant.price == null) return;
    final lines = basket!.lines.toList();
    final old = lines[index];
    if (old.variant.id == variant.id) return;
    final existing = lines.indexWhere((l) => l.variant.id == variant.id);
    final quantity =
        old.quantity + (existing < 0 ? Decimal.zero : lines[existing].quantity);
    if (quantity > variant.available) {
      notice = PosKeys.lowStock;
      changed();
      return;
    }
    final discount =
        old.discount + (existing < 0 ? Decimal.zero : lines[existing].discount);
    final next = PosLine(
      variant: variant,
      quantity: quantity,
      discount: discount,
    );
    if (next.total.isNegative) {
      notice = PosKeys.invalidAmount;
      changed();
      return;
    }
    if (existing < 0) {
      lines[index] = next;
    } else {
      lines[existing] = next;
      lines.removeAt(index);
    }
    _barcodeCache.clear();
    await _update(basket!.change(lines: lines));
  }

  Future<void> quantity(int index, Decimal value) async {
    if (!editable || value <= Decimal.zero) return;
    final lines = basket!.lines.toList();
    if (value > lines[index].variant.available) {
      notice = PosKeys.lowStock;
      changed();
      return;
    }
    final next = lines[index].change(quantity: value);
    if (next.total.isNegative) {
      notice = PosKeys.invalidAmount;
      changed();
      return;
    }
    lines[index] = next;
    await _update(basket!.change(lines: lines));
  }

  Future<void> remove(int index) async {
    if (!editable) return;
    final lines = basket!.lines.toList();
    removed = lines.removeAt(index);
    await _update(basket!.change(lines: lines));
  }

  Future<void> undo() async {
    final line = removed;
    if (!editable || line == null) return;
    final lines = basket!.lines.toList();
    final existing = lines.indexWhere((l) => l.variant.id == line.variant.id);
    if (existing >= 0) {
      final quantity = lines[existing].quantity + line.quantity;
      if (quantity > line.variant.available) {
        notice = PosKeys.lowStock;
        changed();
        return;
      }
      lines[existing] = lines[existing].change(
        quantity: quantity,
        discount: lines[existing].discount + line.discount,
      );
    } else {
      lines.add(line);
    }
    removed = null;
    await _update(basket!.change(lines: lines));
  }

  Decimal gross({int? index}) {
    if (index != null)
      return basket!.lines[index].variant.price!.amount *
          basket!.lines[index].quantity;
    return basket!.lines.fold(
      Decimal.zero,
      (sum, l) => sum + l.variant.price!.amount * l.quantity,
    );
  }

  Decimal discountAllowance({int? index}) {
    final current = basket!;
    final allDiscount =
        current.lines.fold(Decimal.zero, (sum, l) => sum + l.discount) +
        posDecimal(current.discount);
    final existing = index == null
        ? posDecimal(current.discount)
        : current.lines[index].discount;
    final limit = capPercent == null || can('discount.exceptional')
        ? gross()
        : gross() * capPercent! * Decimal.parse('0.01');
    final remaining = limit - allDiscount + existing;
    final rowLimit = index == null
        ? gross() -
              current.lines.fold(Decimal.zero, (sum, l) => sum + l.discount)
        : gross(index: index) *
              (capPercent == null || can('discount.exceptional')
                  ? Decimal.one
                  : capPercent! * Decimal.parse('0.01'));
    final result = remaining < rowLimit ? remaining : rowLimit;
    return result < Decimal.zero ? Decimal.zero : result;
  }

  Future<void> discount(Decimal amount, {int? index}) async {
    if (!editable || !can('sales.discount') || amount < Decimal.zero) return;
    if (amount > discountAllowance(index: index)) {
      notice = PosKeys.discountCap;
      changed();
      return;
    }
    final lines = basket!.lines.toList();
    if (index != null) {
      final next = lines[index].change(discount: amount);
      if (next.total.isNegative) {
        notice = PosKeys.invalidAmount;
        changed();
        return;
      }
      lines[index] = next;
      await _update(basket!.change(lines: lines));
    } else {
      await _update(basket!.change(discount: amount.toString()));
    }
  }

  Future<void> customer(int? id, String? name) async {
    if (basket?.pending != null || !can('sales.create')) return;
    final branch = shift!.branchId;
    final lists = await repo.lists(branch, shift!.terminalId, customer: id);
    final customer = id == null
        ? null
        : await repo.customerContext(session!, id, basket!.currency);
    if (!inScope || lists.isEmpty) throw StateError('Invalid customer scope');
    priceLists
      ..clear()
      ..addAll(lists);
    customerContext = customer;
    _barcodeCache.clear();
    await _update(
      basket!.change(
        customerId: id,
        customerName: name,
        clearCustomer: id == null,
      ),
    );
  }

  Future<void> changeList(
    PosJson list, {
    int? invoiceCurrency,
  }) => perform(() async {
    if (basket?.pending != null) return;
    final currency = invoiceCurrency ?? list['currency_id'] as int;
    final changedCurrency = currency != basket!.currency;
    final next = basket!.change(
      listId: list['price_list_id'] as int,
      currency: currency,
      discount: changedCurrency ? '0' : null,
      lines: changedCurrency
          ? basket!.lines.map((l) => l.change(discount: Decimal.zero)).toList()
          : null,
    );
    if (next.lines.isEmpty) {
      _barcodeCache.clear();
      removed = null;
      if (changedCurrency) customerContext = null;
      await _update(next);
      if (next.customerId != null && changedCurrency) {
        customerContext = await repo.customerContext(
          session!,
          next.customerId!,
          next.currency,
        );
      }
      return;
    }
    final result = await repo.rpc('pos_save_draft', {
      'p_session': session,
      'p_uuid': next.uuid,
      'p_header': next.header,
      'p_items': next.items.map((line) => line..remove('unit_price')).toList(),
    });
    _barcodeCache.clear();
    removed = null;
    if (changedCurrency) customerContext = null;
    await _update(PosBasket.fromDraft(result));
    if (basket!.customerId != null)
      customerContext = await repo.customerContext(
        session!,
        basket!.customerId!,
        basket!.currency,
      );
  });
  Future<void> resumeHeld(String uuid, {bool refresh = false}) =>
      perform(() async {
        if (!inScope || basket?.pending != null || basket?.receipt != null)
          return;
        _saveActiveTab();
        final tabs = List<PosBasket>.of(basketTabs);
        if (tabs.any((t) => t.uuid == uuid)) return;
        var result = await repo.rpc('pos_read_draft', {
          'p_session': session,
          'p_uuid': uuid,
        });
        if (refresh) {
          final response = await repo.rpc('pos_refresh_draft_prices', {
            'p_session': session,
            'p_uuid': uuid,
          });
          result = response['draft'] as PosJson;
        }
        final restored = PosBasket.fromDraft(result);
        if (restored.uuid != uuid) throw StateError('Draft mismatch');
        if (basket!.lines.isEmpty &&
            basket!.customerId == null &&
            basket!.updatedAt == null) {
          tabs[activeBasketTab] = restored;
          await _transition(tabs, activeBasketTab);
        } else {
          tabs.add(restored);
          await _transition(tabs, tabs.length - 1);
        }
      });
  Future<void> clear() => perform(() async {
    if (basket?.pending != null) return;
    if (basket?.updatedAt != null) await repo.discard(session!, basket!.uuid);
    await this.newSale();
  });
  Future<void> newSale() async {
    if (basket?.pending != null || !inScope) return;
    final previous = basket!;
    if (previous.customerId != null && _walkInLists.isNotEmpty) {
      priceLists
        ..clear()
        ..addAll(_walkInLists);
    }
    final defaultList =
        priceLists.where((p) => p['is_default'] == true).firstOrNull ??
        priceLists.firstOrNull;
    final keep = priceLists.any((p) => p['price_list_id'] == previous.listId);
    removed = null;
    customerContext = null;
    _barcodeCache.clear();
    await _update(
      PosBasket(
        uuid: posUuid(),
        listId: keep
            ? previous.listId
            : (defaultList?['price_list_id'] as int? ?? previous.listId),
        currency: previous.currency,
      ),
    );
  }
}
