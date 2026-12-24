import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';

class ProductVariantFacts {
  const ProductVariantFacts({
    this.price,
    this.priceCurrencyId,
    this.quantity,
    this.unitId,
    this.averageCost,
    this.lastPurchaseCost,
    this.costCurrencyId,
  });

  final Decimal? price;
  final int? priceCurrencyId;
  final Decimal? quantity;
  final int? unitId;
  final Decimal? averageCost;
  final Decimal? lastPurchaseCost;
  final int? costCurrencyId;
}

abstract interface class ProductVariantFactsRepository {
  Future<Either<Failure, Map<int, ProductVariantFacts>>> load(
    int productId, {
    required int? branchId,
    int? priceListId,
  });
}
