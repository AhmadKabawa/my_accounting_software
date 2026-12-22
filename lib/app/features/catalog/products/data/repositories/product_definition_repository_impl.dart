import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/product_definition_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/data/models/product_definition_save_result_model.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_command.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/product_definition_repository.dart';

class ProductDefinitionRepositoryImpl
    with RepositoryExecutor
    implements ProductDefinitionRepository {
  const ProductDefinitionRepositoryImpl(this._remote, {this.onSaved});

  final void Function(int productId)? onSaved;

  final ProductDefinitionRemoteDataSource _remote;

  @override
  Future<Either<Failure, String>> suggestModelCode(int? brandId) =>
      execute(() async {
        final result = await _remote.suggestModelCode(brandId);
        return switch (result) {
          ApiSuccess(:final data) => Right<Failure, String>(data.modelCode),
          ApiFailure(:final exception) => Left<Failure, String>(
            ExceptionMapper.map(exception),
          ),
        };
      });

  @override
  Future<Either<Failure, ProductDefinitionSaveResult>> save(
    ProductDefinitionSaveCommand command,
  ) => execute(() async {
    final result = await _remote.save(command);
    if (result case ApiSuccess<ProductDefinitionSaveResultModel>(:final data)) {
      onSaved?.call(data.toEntity().productId);
    }
    return switch (result) {
      ApiSuccess<ProductDefinitionSaveResultModel>(:final data) =>
        Right<Failure, ProductDefinitionSaveResult>(data.toEntity()),
      ApiFailure<ProductDefinitionSaveResultModel>(:final exception) =>
        Left<Failure, ProductDefinitionSaveResult>(
          ExceptionMapper.map(exception),
        ),
    };
  });
}
