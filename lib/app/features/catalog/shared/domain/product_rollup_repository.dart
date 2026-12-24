import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';

enum ProductRollupMeasure {
  price('price'),
  quantity('quantity'),
  averageCost('average_cost'),
  lastPurchaseCost('last_purchase_cost'),
  purchaseUnitCost('purchase_unit_cost');

  const ProductRollupMeasure(this.code);
  final String code;
}

/// A partition returned by the server, not a reconstruction of variant data.
final class ProductRollup extends Equatable {
  const ProductRollup({
    required this.productId,
    required this.measure,
    required this.distinctCount,
    required this.missingCount,
    required this.variantCount,
    required this.outOfStockCount,
    this.currencyId,
    this.currencyCode,
    this.unitId,
    this.priceListId,
    this.minimum,
    this.maximum,
    this.total,
    this.variantIds = const {},
    this.scopeLabel,
  });

  final int productId;
  final ProductRollupMeasure measure;
  final int distinctCount;
  final int missingCount;
  final int variantCount;
  final int outOfStockCount;
  final int? currencyId;
  final String? currencyCode;
  final int? unitId;
  final int? priceListId;
  final Decimal? minimum;
  final Decimal? maximum;
  final Decimal? total;
  final Set<int> variantIds;
  final String? scopeLabel;

  bool get uniform => distinctCount == 1 && missingCount == 0;
  @override
  List<Object?> get props => [
    productId,
    measure,
    distinctCount,
    missingCount,
    variantCount,
    outOfStockCount,
    currencyId,
    currencyCode,
    unitId,
    priceListId,
    minimum,
    maximum,
    total,
    variantIds,
    scopeLabel,
  ];
}

abstract interface class ProductRollupRepository {
  Future<Either<Failure, List<ProductRollup>>> get(
    Iterable<int> productIds,
    Set<ProductRollupMeasure> measures, {
    required int? branchId,
  });
}
