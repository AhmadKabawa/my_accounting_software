import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/entities/basic_sections_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/data/basic_sections_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/basic_sections_repository.dart';

class BasicSectionsRepositoryImpl
    with RepositoryExecutor
    implements BasicSectionsRepository {
  const BasicSectionsRepositoryImpl(this._remote);
  final BasicSectionsRemoteDataSource _remote;

  @override
  Future<Either<Failure, BasicSectionsData>> getProduct(int productId) =>
      execute(() async {
        final result = await _remote.getProduct(productId);
        return switch (result) {
          ApiSuccess<BasicSectionsData?>(:final data) when data != null =>
            Right<Failure, BasicSectionsData>(data),
          ApiSuccess<BasicSectionsData?>() => Left<Failure, BasicSectionsData>(
            const UnexpectedFailure(),
          ),
          ApiFailure<BasicSectionsData?>(:final exception) =>
            Left<Failure, BasicSectionsData>(ExceptionMapper.map(exception)),
        };
      });
}
