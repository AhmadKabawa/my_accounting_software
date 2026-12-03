import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/entities/basic_sections_data.dart';

abstract interface class BasicSectionsRepository {
  Future<Either<Failure, BasicSectionsData>> getProduct(int productId);
}
