import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_command.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_result.dart';

abstract interface class CreateProductDraftRepository {
  Future<Either<Failure, CreateProductDraftResult>> create(
    CreateProductDraftCommand command,
  );
}
