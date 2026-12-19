import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/entities/product_header_summary.dart';

abstract interface class ProductHeaderSummaryRepository {
  Future<Either<Failure, ProductHeaderSummary>> getById(int productId);
}
