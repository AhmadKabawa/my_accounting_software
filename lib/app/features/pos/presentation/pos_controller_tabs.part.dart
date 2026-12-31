part of 'pos_controller.dart';

extension PosControllerTabsExtension on PosController {
  /// Opens a new empty basket tab inheriting the current price list & currency.
  Future<void> addBasketTab() async {
    if (busy || basket == null || basket!.pending != null) return;
    await scans.drained;
    if (busy || basket!.pending != null) return;
    _saveActiveTab();
    final current = basket!;
    final fresh = PosBasket(
      uuid: posUuid(),
      listId: current.listId,
      currency: current.currency,
    );
    basketTabs.add(fresh);
    activeBasketTab = basketTabs.length - 1;
    basket = fresh;
    _barcodeCache.clear();
    draft = null;
    removed = null;
    customerContext = null;
    changed();
    await persist();
  }

  /// Switches to another open basket tab without losing items in the previous one.
  Future<void> switchBasketTab(int index) async {
    if (busy ||
        index < 0 ||
        index >= basketTabs.length ||
        index == activeBasketTab ||
        basket?.pending != null) {
      return;
    }
    await scans.drained;
    if (busy || basket?.pending != null || index >= basketTabs.length ||
        index == activeBasketTab || shift == null) return;
    await perform(() async {
      _saveActiveTab();
      await _commitTabs(List.of(basketTabs), index, changingBasket: true);
    });
  }

  /// Closes a basket tab; if it's the only tab, resets it to a fresh empty basket.
  Future<void> closeBasketTab(int index) async {
    if (busy || index < 0 || index >= basketTabs.length) return;
    await scans.drained;
    if (busy ||
        shift == null ||
        basket?.pending != null ||
        index >= basketTabs.length ||
        basketTabs[index].pending != null ||
        basketTabs[index].receipt != null)
      return;
    if (basketTabs.length == 1) {
      await perform(newSale);
      return;
    }
    await perform(() async {
      _saveActiveTab();
      final tabs = List<PosBasket>.of(basketTabs)..removeAt(index);
      var nextIndex = activeBasketTab;
      if (index < nextIndex || nextIndex == tabs.length) nextIndex--;
      await _commitTabs(tabs, nextIndex, changingBasket: index == activeBasketTab);
    });
  }

  Future<void> _commitTabs(List<PosBasket> tabs, int index, {required bool changingBasket}) async {
    final currentShift = shift!;
    final next = PosBasketSnapshot(tabs, index, lastReceipt: lastReceipt, floorOrders: _floorOrders);
    final context = changingBasket
        ? await _loadBasketCustomer(currentShift, next.active)
        : customerContext;
    if (isClosed || !identical(shift, currentShift)) return;
    _requireShiftScope(currentShift);
    await _persistSnapshot(_storageKeyFor(currentShift.id), next);
    if (isClosed || !identical(shift, currentShift)) return;
    _requireShiftScope(currentShift);
    basketTabs
      ..clear()
      ..addAll(tabs);
    activeBasketTab = index;
    if (changingBasket) {
      basket = next.active;
      customerContext = context;
      _barcodeCache.clear();
      draft = null;
      removed = null;
    }
  }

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
