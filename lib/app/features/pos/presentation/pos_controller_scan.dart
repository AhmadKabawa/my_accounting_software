part of 'pos_controller.dart';

extension PosScanOperations on PosController {
  /// Return the identity of the line actually changed by this scan. A
  /// rejected/unknown scan returns null, and the FIFO queue stays unchanged.
  Future<int?> scan(String raw) async {
    final before = basket;
    final shiftId = session;
    bool valid() =>
        editable &&
        shiftId == session &&
        before?.uuid == basket?.uuid &&
        before?.listId == basket?.listId &&
        before?.currency == basket?.currency;
    int? changedVariant;
    await scans.add(() async {
      if (!valid()) return;
      try {
        for (final code in posBarcodeCandidates(raw)) {
          final cached = _barcodeCache[code];
          var variant =
              cached != null &&
                  DateTime.now().difference(cached.$2) <
                      const Duration(seconds: 60)
              ? cached.$1
              : null;
          if (variant == null) {
            final matches = await repo.catalog(
              session!,
              basket!.listId,
              code,
              barcode: true,
              available: false,
              invoiceCurrency: basket!.currency,
            );
            if (!valid()) return;
            if (matches.length != 1) continue;
            variant = matches.single;
            _barcodeCache[code] = (variant, DateTime.now());
          }
          if (await add(variant)) changedVariant = variant.id;
          return;
        }
        notice = PosKeys.notFound;
        changed();
      } catch (e) {
        report(e);
      }
    });
    return changedVariant;
  }

  Future<bool> add(PosVariant variant) async {
    if (!editable) return false;
    if (variant.price == null) {
      notice = PosKeys.noPrice;
      changed();
      return false;
    }
    final lines = basket!.lines.toList();
    final index = lines.indexWhere((l) => l.variant.id == variant.id);
    final qty = index < 0 ? Decimal.one : lines[index].quantity + Decimal.one;
    if (qty > variant.available) {
      notice = PosKeys.lowStock;
      changed();
      return false;
    }
    if (index < 0) {
      lines.add(
        PosLine(variant: variant, quantity: qty, discount: Decimal.zero),
      );
    } else {
      lines[index] = lines[index].change(quantity: qty);
    }
    addedVariant = variant.id;
    notice = null;
    await _update(basket!.change(lines: lines));
    return true;
  }
}
