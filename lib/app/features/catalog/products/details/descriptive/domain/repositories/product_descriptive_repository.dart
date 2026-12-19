import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/domain/entities/product_descriptive_data.dart';

abstract interface class ProductDescriptiveRepository {
  Future<Either<Failure, ProductDescriptiveData>> load(int productId);
}
