import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_command.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_result.dart';

class CreateProductDraftUseCase {
  const CreateProductDraftUseCase(this._repository);
  final CreateProductDraftRepository _repository;

  Future<Either<Failure, CreateProductDraftResult>> call(
    CreateProductDraftCommand command,
  ) => _repository.create(command);
}
