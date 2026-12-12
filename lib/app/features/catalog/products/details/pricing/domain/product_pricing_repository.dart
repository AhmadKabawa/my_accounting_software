import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
abstract interface class ProductPricingRepository {
  Future<Either<Failure,List<ProductVariantPricing>>> getProductPricing(int productId,int priceListId);
  Future<Either<Failure,ProductPriceMutationResult>> setVariantsPrice(List<int> ids,int priceListId,String amount);
  Future<Either<Failure,ProductPriceMutationResult>> clearVariantsPrice(List<int> ids,int priceListId);
  Future<Either<Failure,List<ProductCostPreview>>> previewCostChange(List<int> ids,String newCost);
  Future<Either<Failure,Unit>> setModelCost(int productId,String cost,int currencyId,String reason);
  Future<Either<Failure,Unit>> setVariantCost(int variantId,String cost,int currencyId,String reason);
  Future<Either<Failure,List<ProductPricingPriceList>>> getActivePriceLists();
  Future<Either<Failure,List<ProductPricingCurrency>>> getCurrencies();
  Future<Either<Failure,List<ProductPricingExchangeRate>>> getLatestApprovedExchangeRates();
}