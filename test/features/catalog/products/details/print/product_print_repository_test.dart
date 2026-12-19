import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/data/product_print_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/data/product_print_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_selection.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Remote implements ProductPrintRemoteDataSource {
  final batches = <List<int>>[];
  final requestedPriceLists = <List<int>>[];
  final requestedCurrencies = <List<int>>[];

  @override
  Future<ApiResult<Map<String, Object?>>> load({
    required List<int> variantIds,
    required List<int> priceListIds,
    required List<int> currencyIds,
  }) async {
    batches.add(variantIds);
    requestedPriceLists.add(priceListIds);
    requestedCurrencies.add(currencyIds);
    return const ApiSuccess(<String, Object?>{});
  }
}

void main() {
  test(
    'variant ids are deduplicated and split into batches of at most 500',
    () async {
      final remote = _Remote();
      final repository = ProductPrintRepositoryImpl(remote);
      final ids = [...List.generate(501, (index) => index + 1), 1, 2];

      final result = await repository.load(
        variantIds: ids,
        selection: ProductPrintSelection(),
      );

      expect(result.isRight(), isTrue);
      expect(remote.batches.map((batch) => batch.length), [500, 1]);
      expect(remote.batches.expand((batch) => batch).toSet().length, 501);
    },
  );

  test('selection enforces the five price-list and four currency limits', () {
    final selection = ProductPrintSelection(
      priceListIds: [1, 2, 3, 4, 5, 6],
      currencyIds: [10, 20, 30, 40, 50],
    );
    expect(selection.priceListIds, [1, 2, 3, 4, 5]);
    expect(selection.currencyIds, [10, 20, 30, 40]);
  });

  test('withoutPrices removes every price identifier', () {
    final selection = ProductPrintSelection(
      priceListIds: [1, 2],
      currencyIds: [10, 20],
    ).withoutPrices();
    expect(selection.priceListIds, isEmpty);
    expect(selection.currencyIds, isEmpty);
  });
}
