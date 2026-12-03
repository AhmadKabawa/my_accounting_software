import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/entities/basic_sections_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/basic_sections_repository.dart';

class GetBasicSectionsUseCase {
  const GetBasicSectionsUseCase(this._repository);
  final BasicSectionsRepository _repository;

  Future<Either<Failure, BasicSectionsData>> call(int productId) =>
      _repository.getProduct(productId);
}
