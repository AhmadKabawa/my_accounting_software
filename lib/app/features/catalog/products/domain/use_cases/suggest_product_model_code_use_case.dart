import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/product_definition_repository.dart';

class SuggestProductModelCodeUseCase {
  const SuggestProductModelCodeUseCase(this._repository);

  final ProductDefinitionRepository _repository;

  Future<Either<Failure, String>> call(int? brandId) =>
      _repository.suggestModelCode(brandId);
}
