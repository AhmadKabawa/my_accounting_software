import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/di/products_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

void main() {
  test(
    'default details ordering follows stages before local block order',
    () async {
      await sl.reset();
      addTearDown(() async => sl.reset());
      initProductsDI();

      final details =
          sl<ProductBlockRegistry>().all
              .where((block) => block.tab == ProductDetailsTab.details)
              .toList()
            ..sort((left, right) {
              final stageOrder = left.stage.index.compareTo(right.stage.index);
              return stageOrder == 0
                  ? left.order.compareTo(right.order)
                  : stageOrder;
            });

      expect(details.map((block) => block.id).toList(), [
        '01.3',
        '01.4',
        '01.8',
        '01.5',
        '01.6',
        '03.2',
        '04.1',
      ]);
      expect(
        details.indexWhere((block) => block.id == '04.1'),
        greaterThan(details.indexWhere((block) => block.id == '01.3')),
      );
    },
  );
}
