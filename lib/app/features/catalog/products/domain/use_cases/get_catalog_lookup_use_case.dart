import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/catalog_lookup_repository.dart';

class GetCatalogLookupUseCase {
  const GetCatalogLookupUseCase(this._repository);
  final CatalogLookupRepository _repository;
  Future<Either<Failure, List<CatalogLookup>>> call(CatalogLookupKind kind) =>
      _repository.getLookup(kind);

  Future<Either<Failure, CatalogLookup?>> byId(
    CatalogLookupKind kind,
    int id,
  ) => _repository.getLookupById(kind, id);
}
