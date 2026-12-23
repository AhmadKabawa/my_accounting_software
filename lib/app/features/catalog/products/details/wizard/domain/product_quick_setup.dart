import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';

typedef ProductQuickCurrency = ({int id, String code, int decimals});
typedef ProductQuickPriceList = ({
  int id,
  String name,
  ProductQuickCurrency currency,
  bool isDefault,
});

class ProductQuickSetup {
  const ProductQuickSetup({
    required this.name,
    required this.draft,
    required this.complete,
    required this.variantIds,
    required this.baseCurrency,
    required this.priceLists,
  });

  final String name;
  final bool draft;
  final bool complete;
  final List<int> variantIds;
  final ProductQuickCurrency? baseCurrency;
  final List<ProductQuickPriceList> priceLists;

  bool get canFinish =>
      draft &&
      !complete &&
      variantIds.isNotEmpty &&
      variantIds.length <= 500 &&
      baseCurrency != null &&
      priceLists.isNotEmpty;
}

abstract interface class ProductQuickSetupRepository {
  Future<Either<Failure, ProductQuickSetup>> load(int productId, int branchId);

  Future<Either<Failure, ProductQuickSetup>> finish({
    required int productId,
    required int branchId,
    required List<int> variantIds,
    required int priceListId,
    required Decimal price,
    required Decimal cost,
    required String reason,
  });
}
