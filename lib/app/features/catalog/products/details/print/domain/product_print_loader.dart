import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

import 'product_print_data.dart';
import 'product_print_record_builder.dart';
import 'product_print_repository.dart';
import 'product_print_selection.dart';

final class ProductPrintLoadResult {
  const ProductPrintLoadResult({
    required this.records,
    required this.missingVariantIds,
    required this.inactiveVariantIds,
    required this.priceStatusByVariant,
  });

  final List<({int variantId, PrintRecord record})> records;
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

  Future<ProductPrintLoadResult> load(
    List<int> variantIds,
    ProductPrintSelection selection,
  ) async {
    final canReadPrices = _access.canAny(const [
      Permission('catalog.manage'),
      Permission('pricing.manage'),
    ]);
    final effectiveSelection =
        canReadPrices ? selection : selection.withoutPrices();
    final data = await _repository.load(
      variantIds: variantIds,
      selection: effectiveSelection,
    );
    final records = <({int variantId, PrintRecord record})>[];
    final inactive = <int>[];
    final priceStatuses = <int, String>{};
    for (final item in data.items) {
      if (!item.isActive) {
        inactive.add(item.variantId);
        continue;
      }
      final built = ProductPrintRecordBuilder.build(
        item,
        data,
        effectiveSelection,
      );
      records.add((variantId: item.variantId, record: built.record));
      priceStatuses[item.variantId] = built.priceStatus;
    }
    return ProductPrintLoadResult(
      records: List.unmodifiable(records),
      missingVariantIds: data.missingVariantIds,
      inactiveVariantIds: List.unmodifiable(inactive),
      priceStatusByVariant: Map.unmodifiable(priceStatuses),
    );
  }
}
