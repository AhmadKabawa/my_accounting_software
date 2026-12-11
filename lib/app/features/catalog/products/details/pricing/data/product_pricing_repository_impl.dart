import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_model.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
class ProductPricingRepositoryImpl with RepositoryExecutor implements ProductPricingRepository {
  const ProductPricingRepositoryImpl(this._remote);
  final ProductPricingRemoteDataSource _remote;
  @override
  Future<Either<Failure,List<ProductVariantPricing>>> getProductPricing(int productId,int priceListId) =>
    execute(() async { final r=await _remote.getProductPricing(productId,priceListId); return switch(r) {
      ApiSuccess(:final data)=>Right(data.map((m)=>m.toEntity()).toList()),
      ApiFailure(:final exception)=>Left(ExceptionMapper.map(exception)),
    };});
  @override
  Future<Either<Failure,ProductPriceMutationResult>> setVariantsPrice(List<int> ids,int listId,String amount) =>
    _mutation(()=>_remote.setVariantsPrice(ids,listId,amount));
  @override
  Future<Either<Failure,ProductPriceMutationResult>> clearVariantsPrice(List<int> ids,int listId) =>
    _mutation(()=>_remote.clearVariantsPrice(ids,listId));
  @override
  Future<Either<Failure,List<ProductCostPreview>>> previewCostChange(List<int> ids,String cost) =>
    execute(() async { final r=await _remote.previewCostChange(ids,cost); return switch(r) {
      ApiSuccess(:final data)=>Right(data.map((m)=>m.toEntity()).toList()),
      ApiFailure(:final exception)=>Left(ExceptionMapper.map(exception)),
    };});
  Future<Either<Failure,ProductPriceMutationResult>> _mutation(Future<ApiResult<ProductPriceMutationModel>> Function() action) =>
    execute(() async { final r=await action(); return switch(r) {
      ApiSuccess(:final data)=>Right(data.toEntity()),
      ApiFailure(:final exception)=>Left(ExceptionMapper.map(exception)),
    };});
}