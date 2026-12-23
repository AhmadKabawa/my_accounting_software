import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/costs/domain/cost_adjustment.dart';

void main() {
  test('batch uses exact scope and does not invent a uniform old cost', () {
    final batch = CostAdjustment.fromBatch({
      'batch_cursor': 10,
      'product_id': 2,
      'variant_count': 2,
      'occurred_at': '2026-12-22T00:00:00Z',
      'reason': 'fixture',
      'changes': [
        {
          'variant_id': 1,
          'old_cost': 5,
          'new_cost': 8,
          'input_cost': 8,
          'currency_id': 1,
        },
        {
          'variant_id': 3,
          'old_cost': 6,
          'new_cost': 8,
          'input_cost': 8,
          'currency_id': 1,
        },
      ],
    });
    expect(batch.variantIds, {1, 3});
    expect(batch.productId, 2);
    expect(batch.oldCostBase, isNull);
    expect(batch.newCostBase, '8');
    expect(batch.variantCount, 2);
  });
}
