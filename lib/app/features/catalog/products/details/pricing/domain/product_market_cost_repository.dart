import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_market_cost_model.dart';

abstract interface class ProductMarketCostRepository {
  Future<Either<Failure, List<ProductMarketCost>>> getProductMarketCosts(int productId);
  Future<Either<Failure, List<ProductMarketCost>>> getVariantMarketCostHistory(int variantId);
  Future<Either<Failure, int>> setVariantsMarketCost(List<int> variantIds, String amount, int currencyId, String reason);
}
