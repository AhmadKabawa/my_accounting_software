import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_scope.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/stock_count_draft.dart';

void main() {
  test(
    'same value targets only selected cells, explicit zero is not blank',
    () {
      final draft = StockCountDraft([
        const ScopedVariant(id: 1, colorId: 1, sizeId: 1),
        const ScopedVariant(id: 2, colorId: 1, sizeId: 2),
        const ScopedVariant(id: 3, colorId: 2, sizeId: 1),
      ]);
      expect(draft.apply(ByColors<int>({1}), '0'), isTrue);
      expect(draft.counts, {1: '0', 2: '0'});
      expect(draft.set(1, ''), isTrue);
      expect(draft.counts, {2: '0'});
      expect(draft.set(999, '1'), isFalse);
      expect(draft.apply(ByColors<int>({9}), '3'), isFalse);
      expect(draft.apply(const WholeProduct<int>(), '-1'), isFalse);
    },
  );
}
