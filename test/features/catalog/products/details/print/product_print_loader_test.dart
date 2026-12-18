import 'product_print_fakes.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_loader.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_selection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'prices are not requested without catalog or pricing permission',
    () async {
      final access = await printAccess(const []);
      final repository = FakeProductPrintRepository(printFixture());
      final loader = ProductPrintLoader(repository: repository, access: access);

      final result = await loader.load([
        1,
        2,
      ], ProductPrintSelection(priceListIds: [10], currencyIds: [20]));

      expect(repository.selection?.priceListIds, isEmpty);
      expect(repository.selection?.currencyIds, isEmpty);
      result.fold((_) => fail('unexpected failure'), (loaded) {
        expect(loaded.records, hasLength(1));
        expect(loaded.records.single.variantId, 1);
        expect(loaded.inactiveVariantIds, [2]);
        expect(loaded.missingVariantIds, [99]);
        expect(loaded.priceStatusByVariant[1], 'unavailable');
        expect(loaded.priceStatusByVariant[2], 'inactive');
        expect(loaded.priceStatusByVariant[99], 'missing');
      });
      await access.close();
    },
  );

  test('catalog permission allows the selected price data request', () async {
    final access = await printAccess([const Permission('catalog.manage')]);
    final repository = FakeProductPrintRepository(printFixture());
    final loader = ProductPrintLoader(repository: repository, access: access);

    await loader.load([
      1,
    ], ProductPrintSelection(priceListIds: [10], currencyIds: [20]));

    expect(repository.selection?.priceListIds, [10]);
    expect(repository.selection?.currencyIds, [20]);
    await access.close();
  });
}
