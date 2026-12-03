import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/catalog_lookup_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_page.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/catalog_lookup_repository.dart';

class CatalogLookupRepositoryImpl
    with RepositoryExecutor
    implements CatalogLookupRepository {
  const CatalogLookupRepositoryImpl(this._remote);
  final CatalogLookupRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<CatalogLookup>>> getLookup(
    CatalogLookupKind kind,
  ) => execute(() async {
    final result = await _remote.getLookup(kind);
    return switch (result) {
      ApiSuccess<List<CatalogLookup>>(:final data) => Right(data),
      ApiFailure<List<CatalogLookup>>(:final exception) => Left(
        ExceptionMapper.map(exception),
      ),
    };
  });

  @override
  Future<Either<Failure, LookupPage>> searchLookup(
    CatalogLookupKind kind,
    LookupQuery query,
  ) => execute(() async {
    final result = await _remote.searchLookup(kind, query);
    return switch (result) {
      ApiSuccess<PaginatedResult<CatalogLookup>>(:final data) =>
        Right(LookupPage.fromPaginated(data)),
      ApiFailure<PaginatedResult<CatalogLookup>>(:final exception) =>
        Left(ExceptionMapper.map(exception)),
    };
  });
}
