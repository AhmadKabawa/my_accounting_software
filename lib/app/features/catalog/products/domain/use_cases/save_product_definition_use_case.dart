import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_command.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/product_definition_repository.dart';

class SaveProductDefinitionUseCase {
  const SaveProductDefinitionUseCase(this._repository);

  final ProductDefinitionRepository _repository;

  Future<Either<Failure, ProductDefinitionSaveResult>> call(
    ProductDefinitionSaveCommand command,
  ) => _repository.save(command);
}
