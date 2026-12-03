import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/entities/product_header_summary.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/repositories/product_header_summary_repository.dart';

class GetProductHeaderSummaryUseCase {
  const GetProductHeaderSummaryUseCase(this._repository);

  final ProductHeaderSummaryRepository _repository;

  Future<Either<Failure, ProductHeaderSummary>> call(int productId) =>
      _repository.getById(productId);
}
