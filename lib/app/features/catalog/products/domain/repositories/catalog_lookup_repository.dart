import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

abstract interface class CatalogLookupRepository {
  Future<Either<Failure, List<CatalogLookup>>> getLookup(
    CatalogLookupKind kind,
  );
}
