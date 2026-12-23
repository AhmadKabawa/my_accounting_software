import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/features/costs/domain/cost_adjustment.dart';
import 'package:accounting_software/app/features/costs/domain/cost_adjustment_scope.dart';

void main() {
  test(
    'batch scope displays current names and keeps the original variant IDs',
    () {
      final row = CostAdjustment.fromBatch({
        'product_id': 9,
        'batch_cursor': 27,
        'scope_json': {
          'type': 'byColors',
          'product_name': 'Model',
          'color_names': ['Ink'],
          'size_names': ['S', 'M'],
        },
        'variant_count': 2,
        'occurred_at': '2026-12-22T12:00:00Z',
        'changes': [
          {'variant_id': 11, 'sku': 'INK-S'},
          {'variant_id': 12, 'sku': 'INK-M'},
        ],
      });

      expect(row.targetName, 'Model');
      expect(row.scope?.kind, CostAdjustmentScopeKind.colors);
      expect(row.scope?.colors, ['Ink']);
      expect(row.variantIds, {11, 12});
      expect(row.copyWith(baseCurrencyDecimalPlaces: 3).scope, row.scope);
    },
  );

  test('batches from an older database retain the product ID fallback', () {
    final row = CostAdjustment.fromBatch({
      'product_id': 9,
      'batch_cursor': 27,
      'variant_count': 1,
      'occurred_at': '2026-12-22T12:00:00Z',
      'changes': [
        {'variant_id': 11},
      ],
    });

    expect(row.targetName, '#9');
    expect(row.variantIds, {11});
  });
}
