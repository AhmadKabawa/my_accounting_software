import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import '../entities/product_color.dart';
import '../repositories/product_color_repository.dart';

class GetProductColorsUseCase {
  const GetProductColorsUseCase(this._repository);
  final ProductColorRepository _repository;
  Future<Either<Failure, List<ProductColor>>> call(int productId) =>
      _repository.getProductColors(productId);
}

class GetActiveReferenceColorsUseCase {
  const GetActiveReferenceColorsUseCase(this._repository);
  final ProductColorRepository _repository;
  Future<Either<Failure, List<ProductColorReference>>> call() =>
      _repository.getActiveReferenceColors();
}

class GetColorIdsUsedByVariantsUseCase {
  const GetColorIdsUsedByVariantsUseCase(this._repository);
  final ProductColorRepository _repository;
  Future<Either<Failure, Set<int>>> call(int productId) =>
      _repository.getColorIdsUsedByVariants(productId);
}
