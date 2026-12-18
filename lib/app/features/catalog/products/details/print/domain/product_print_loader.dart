import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

import 'product_print_record_builder.dart';
import 'product_print_repository.dart';
import 'product_print_selection.dart';

final class ProductPrintLoadedRecord {
  const ProductPrintLoadedRecord({
    required this.variantId,
    required this.record,
  });

  final int variantId;
  final PrintRecord record;
}

final class ProductPrintLoadResult {
  const ProductPrintLoadResult({
    required this.records,
    required this.missingVariantIds,
    required this.inactiveVariantIds,
    required this.priceStatusByVariant,
  });

  final List<ProductPrintLoadedRecord> records;
  final List<int> missingVariantIds;
  final List<int> inactiveVariantIds;
  final Map<int, String> priceStatusByVariant;
}

final class ProductPrintLoader {
  const ProductPrintLoader({
    required ProductPrintRepository repository,
    required AccessCubit access,
  })  : _repository = repository,
        _access = access;

  final ProductPrintRepository _repository;
  final AccessCubit _access;

  Future<Either<Failure, ProductPrintLoadResult>> load(
    List<int> variantIds,
    ProductPrintSelection selection,
  ) async {
    final canReadPrices = _access.canAny(const [
      Permission('catalog.manage'),
      Permission('pricing.manage'),
    ]);
    final effectiveSelection =
        canReadPrices ? selection : selection.withoutPrices();
    final loaded = await _repository.load(
      variantIds: variantIds,
      selection: effectiveSelection,
    );
    return loaded.fold(
      (failure) => Left(failure),
      (data) {
        final records = <ProductPrintLoadedRecord>[];
        final inactive = <int>[];
        final priceStatuses = <int, String>{};
        for (final item in data.items) {
          if (!item.isActive) {
            inactive.add(item.variantId);
            priceStatuses[item.variantId] = 'inactive';
            continue;
          }
          final built = ProductPrintRecordBuilder.build(
            item,
            ProductPrintBuildOptions(
              selection: effectiveSelection,
              currencies: data.currencies,
              priceLists: data.priceLists,
            ),
          );
          records.add(
            ProductPrintLoadedRecord(
              variantId: item.variantId,
              record: built.record,
            ),
          );
          priceStatuses[item.variantId] = built.priceStatus;
        }
        for (final missingId in data.missingVariantIds) {
          priceStatuses.putIfAbsent(missingId, () => 'missing');
        }
        return Right(
          ProductPrintLoadResult(
            records: List.unmodifiable(records),
            missingVariantIds: data.missingVariantIds,
            inactiveVariantIds: List.unmodifiable(inactive),
            priceStatusByVariant: Map.unmodifiable(priceStatuses),
          ),
        );
      },
    );
  }
}
