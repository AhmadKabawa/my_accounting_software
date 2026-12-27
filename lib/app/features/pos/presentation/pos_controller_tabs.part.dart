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
    if (busy || basket?.pending != null || index >= basketTabs.length) return;
    _saveActiveTab();
    activeBasketTab = index;
    basket = basketTabs[index];
    _barcodeCache.clear();
    draft = null;
    removed = null;
    customerContext = null;
    if (basket!.customerId != null && session != null) {
      try {
        customerContext = await repo.customerContext(
          session!,
          basket!.customerId!,
          basket!.currency,
        );
      } catch (e) {
        report(e);
      }
    }
    changed();
    await persist();
  }

  /// Closes a basket tab; if it's the only tab, resets it to a fresh empty basket.
  Future<void> closeBasketTab(int index) async {
    if (busy || index < 0 || index >= basketTabs.length) return;
    await scans.drained;
    if (busy ||
        basket?.pending != null ||
        index >= basketTabs.length ||
        basketTabs[index].pending != null ||
        basketTabs[index].receipt != null)
      return;
    if (basketTabs.length == 1) {
      await newSale();
      return;
    }
    _saveActiveTab();
    final closingActive = index == activeBasketTab;
    basketTabs.removeAt(index);
    if (activeBasketTab >= basketTabs.length) {
      activeBasketTab = basketTabs.length - 1;
    } else if (index < activeBasketTab) {
      activeBasketTab--;
    }
    if (closingActive) {
      basket = basketTabs[activeBasketTab];
      _barcodeCache.clear();
      draft = null;
      removed = null;
      customerContext = null;
      if (basket!.customerId != null && session != null) {
        try {
          customerContext = await repo.customerContext(
            session!,
            basket!.customerId!,
            basket!.currency,
          );
        } catch (e) {
          report(e);
        }
      }
    }
    changed();
    await persist();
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
