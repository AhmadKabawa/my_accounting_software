part of 'pos_controller.dart';

extension PosControllerTabsExtension on PosController {
  Future<void> _transition(List<PosBasket> tabs, int index) async {
    final next = PosBasketSnapshot(tabs, index);
    final sessionValue = shift!;
    final active = next.active;
    final lists = active.customerId == basket!.customerId
        ? List<PosJson>.of(priceLists)
        : await repo.lists(
            sessionValue.branchId,
            sessionValue.terminalId,
            customer: active.customerId,
          );
    if (lists.isEmpty) throw StateError('No permitted price list');
    final customer = await _contextFor(sessionValue.id, active);
    if (!inScope || session != sessionValue.id) return;
    await _enqueue(_storageKey, next.encode());
    if (inScope && session == sessionValue.id) _publish(next, lists, customer);
  }

  Future<void> _tabs(Future<void> Function(List<PosBasket>) update) async {
    if (!editable) return;
    final before = basket!.uuid;
    await scans.drained;
    if (!editable || basket?.uuid != before) return;
    await perform(() async {
      _saveActiveTab();
      await update(List.of(basketTabs));
    });
  }

  Future<void> addBasketTab() => _tabs((tabs) async {
    final allowed = basket!.customerId == null ? priceLists : _walkInLists;
    final list =
        allowed
            .where((p) => p['price_list_id'] == basket!.listId)
            .firstOrNull ??
        allowed.where((p) => p['is_default'] == true).firstOrNull ??
        allowed.firstOrNull;
    if (list == null) throw StateError('No walk-in price list');
    tabs.add(
      PosBasket(
        uuid: posUuid(),
        listId: list['price_list_id'] as int,
        currency: basket!.currency,
      ),
    );
    await _transition(tabs, tabs.length - 1);
  });

  Future<void> switchBasketTab(int index) => _tabs((tabs) async {
    if (index < 0 || index >= tabs.length || index == activeBasketTab) return;
    await _transition(tabs, index);
  });

  Future<void> closeBasketTab(int index) => _tabs((tabs) async {
    if (index < 0 ||
        index >= tabs.length ||
        tabs[index].pending != null ||
        tabs[index].receipt != null)
      return;
    if (tabs.length == 1) return newSale();
    tabs.removeAt(index);
    final active = index < activeBasketTab
        ? activeBasketTab - 1
        : activeBasketTab;
    if (index != activeBasketTab) {
      final next = PosBasketSnapshot(tabs, active);
      final currentShift = shift;
      await _enqueue(_storageKey, next.encode());
      if (!inScope || !identical(currentShift, shift)) return;
      basketTabs
        ..clear()
        ..addAll(tabs);
      activeBasketTab = active;
      return;
    }
    await _transition(tabs, active < tabs.length ? active : tabs.length - 1);
  });

  void _saveActiveTab() {
    final current = basket;
    if (current == null) return;
    if (basketTabs.isEmpty) {
      basketTabs.add(current);
      activeBasketTab = 0;
    } else if (activeBasketTab >= 0 && activeBasketTab < basketTabs.length) {
      basketTabs[activeBasketTab] = current;
    }
  }
}
