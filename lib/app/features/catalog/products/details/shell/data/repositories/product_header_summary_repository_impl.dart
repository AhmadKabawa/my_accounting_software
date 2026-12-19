import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/data/datasources/product_header_summary_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/entities/product_header_summary.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/repositories/product_header_summary_repository.dart';

class ProductHeaderSummaryRepositoryImpl
    implements ProductHeaderSummaryRepository {
  const ProductHeaderSummaryRepositoryImpl(this._remoteDataSource);

  final ProductHeaderSummaryRemoteDataSource _remoteDataSource;

  @override
  Future<Either<Failure, ProductHeaderSummary>> getById(int productId) async {
    final result = await _remoteDataSource.getById(productId);
    return result.when(
      success: (rows) => rows.isEmpty
          ? const Left(NotFoundFailure())
          : Right(rows.first.toEntity()),
      failure: (exception) => Left(ExceptionMapper.map(exception)),
    );
  }
}
