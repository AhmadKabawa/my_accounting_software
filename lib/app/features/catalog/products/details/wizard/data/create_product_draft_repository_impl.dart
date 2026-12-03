import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/data/create_product_draft_model.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/data/create_product_draft_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_command.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/product_slug_conflict_failure.dart';

class CreateProductDraftRepositoryImpl
    with RepositoryExecutor
    implements CreateProductDraftRepository {
  const CreateProductDraftRepositoryImpl(this._remote);
  final CreateProductDraftRemoteDataSource _remote;

  @override
  Future<Either<Failure, CreateProductDraftResult>> create(
    CreateProductDraftCommand command,
  ) => execute(() async {
    final result = await _remote.create(command);
    return switch (result) {
      ApiSuccess<CreateProductDraftModel>(:final data) =>
        Right<Failure, CreateProductDraftResult>(data.toEntity()),
      ApiFailure<CreateProductDraftModel>(:final exception) =>
        Left<Failure, CreateProductDraftResult>(
          exception is ApiException && exception.statusCode == 409 ||
                  exception is ApiException && exception.errorCode == '23505'
              ? const ProductSlugConflictFailure()
              : ExceptionMapper.map(exception),
        ),
    };
  });
}
