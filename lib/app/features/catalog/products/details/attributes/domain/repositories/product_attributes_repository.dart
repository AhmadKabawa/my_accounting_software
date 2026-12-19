import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/domain/entities/product_attributes_data.dart';

abstract interface class ProductAttributesRepository {
  Future<Either<Failure, ProductAttributesData>> load({
    required int productId,
    required int productTypeId,
  });

  Future<Either<Failure, int>> countValuesRemovedByTypeChange({
    required int productId,
    required int nextProductTypeId,
    required Set<int> currentAttributeIds,
    required Set<int> currentOptionSetIds,
  });
}
