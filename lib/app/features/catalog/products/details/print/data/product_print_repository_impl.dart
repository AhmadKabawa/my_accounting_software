import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';

import '../domain/product_print_data.dart';
import '../domain/product_print_repository.dart';
import '../domain/product_print_selection.dart';
import 'product_print_remote_data_source.dart';

final class ProductPrintRepositoryImpl implements ProductPrintRepository {
  const ProductPrintRepositoryImpl(this._remote);

  final ProductPrintRemoteDataSource _remote;

  @override
  Future<Either<Failure, ProductPrintData>> load({
    required List<int> variantIds,
    required ProductPrintSelection selection,
  }) async {
    final ids = variantIds.where((id) => id > 0).toSet().toList();
    if (ids.isEmpty) {
      return Right(ProductPrintData.fromJson(const <String, Object?>{}));
    }
    final items = <ProductPrintItem>[];
    final missing = <int>{};
    final currencies = <int, ProductPrintCurrency>{};
    final priceLists = <int, ProductPrintPriceList>{};
    DateTime? generatedAt;
    DateTime? priceAt;

    for (var start = 0; start < ids.length; start += 500) {
      final end = (start + 500).clamp(0, ids.length).toInt();
      final batch = ids.sublist(start, end);
      final result = await _remote.load(
        variantIds: batch,
        priceListIds: selection.priceListIds,
        currencyIds: selection.currencyIds,
        branchId: selection.branchId,
      );
      switch (result) {
        case ApiFailure(:final exception):
          return Left(ExceptionMapper.map(exception));
        case ApiSuccess(:final data):
          final parsed = ProductPrintData.fromJson(data);
          generatedAt ??= parsed.generatedAt;
          priceAt ??= parsed.priceAt;
          items.addAll(parsed.items);
          missing.addAll(parsed.missingVariantIds);
          for (final currency in parsed.currencies) {
            currencies[currency.id] = currency;
          }
          for (final list in parsed.priceLists) {
            priceLists[list.id] = list;
          }
      }
    }

    return Right(
      ProductPrintData(
        generatedAt: generatedAt,
        priceAt: priceAt,
        currencies: List.unmodifiable(currencies.values),
        priceLists: List.unmodifiable(priceLists.values),
        missingVariantIds: List.unmodifiable(missing),
        items: List.unmodifiable(items),
      ),
    );
  }
}
