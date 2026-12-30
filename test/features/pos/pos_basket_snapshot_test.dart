import 'dart:convert';

import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_basket_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('legacy payload migrates without replacing UUID or frozen request', () {
    final basket = PosBasket(
      uuid: 'legacy-uuid',
      listId: 5,
      currency: 3,
      pending: {'p_uuid': 'legacy-uuid', 'p_expected_total': '12.50'},
    );
    final migrated = PosBasketSnapshot.decode(jsonEncode(basket.toJson()));
    expect(migrated.activeIndex, 0);
    expect(migrated.active.toJson(), basket.toJson());
    final restored = PosBasketSnapshot.decode(migrated.encode());
    expect(restored.active.toJson(), basket.toJson());
  });

  test('all tabs and selection survive secure storage payload round-trip', () {
    final tabs = [
      PosBasket(uuid: 'first', listId: 5, currency: 3),
      PosBasket(
        uuid: 'second',
        listId: 6,
        currency: 4,
        pending: {'p_uuid': 'second', 'p_expected_total': '9.00'},
      ),
    ];
    final restored = PosBasketSnapshot.decode(
      PosBasketSnapshot(tabs, 1).encode(),
    );
    expect(restored.activeIndex, 1);
    expect(
      restored.tabs.map((tab) => tab.toJson()),
      tabs.map((tab) => tab.toJson()),
    );
    expect(restored.active.uuid, 'second');
  });

  test('the last receipt survives independently of the active basket', () {
    final current = PosBasket(uuid: 'new-sale', listId: 5, currency: 3);
    const receipt = {
      'uuid': 'previous-sale',
      'status': 'POSTED',
      'invoice_number': 'POS-500',
    };
    final snapshot = PosBasketSnapshot([current], 0, lastReceipt: receipt);
    final restored = PosBasketSnapshot.decode(snapshot.encode());
    expect(restored.lastReceipt, receipt);
    expect(restored.active.uuid, 'new-sale');
    expect(restored.active.receipt, isNull);
    expect(restored.active.pending, isNull);
  });

  test('invalid envelope cannot silently replace persisted baskets', () {
    expect(
      () =>
          PosBasketSnapshot.decode('{"version":2,"active_index":0,"tabs":[]}'),
      throwsFormatException,
    );
    expect(
      () => PosBasketSnapshot.decode('{"version":99}'),
      throwsFormatException,
    );
  });
}
