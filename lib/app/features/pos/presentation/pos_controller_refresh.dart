part of 'pos_controller.dart';

extension PosRefreshOperations on PosController {
  /// Accepting new prices is explicit; never silently replace the unit price
  /// during checkout. Keep the saved snapshot even if refresh subsequently
  /// fails, so the next attempt uses the correct optimistic version.
  Future<void> refreshPrices() => perform(() async {
    if (basket?.pending != null || basket!.lines.isEmpty) return;
    final current = basket!;
    final saved = await repo.rpc('pos_save_draft', {
      'p_session': session,
      'p_uuid': current.uuid,
      'p_header': current.header,
      'p_items': current.items.map((row) => row..remove('unit_price')).toList(),
    });
    await _update(PosBasket.fromDraft(saved));
    final result = await repo.rpc('pos_refresh_draft_prices', {
      'p_session': session,
      'p_uuid': current.uuid,
    });
    _barcodeCache.clear();
    final refreshedDraft = result['draft'] as PosJson;
    await _update(PosBasket.fromDraft(refreshedDraft));
    draft = refreshedDraft;
    changed();
  });
}
