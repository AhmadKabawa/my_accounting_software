import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_page.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/catalog_lookup_repository.dart';

class GetCatalogLookupUseCase {
  const GetCatalogLookupUseCase(this._repository);
  final CatalogLookupRepository _repository;

  Future<Either<Failure, List<CatalogLookup>>> call(CatalogLookupKind kind) =>
      _repository.getLookup(kind);

  Future<Either<Failure, LookupPage>> search(
    CatalogLookupKind kind,
    LookupQuery query,
  ) => _repository.searchLookup(kind, query);
}
