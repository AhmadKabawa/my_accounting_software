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
  Future<Either<Failure, CatalogLookup?>> getLookupById(
    CatalogLookupKind kind,
    int id,
  ) => execute(() async {
    final result = await _remote.getLookupById(kind, id);
    return switch (result) {
      ApiSuccess<List<CatalogLookup>>(:final data) => Right(
        data.length == 1 ? data.single : null,
      ),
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
    if (kind.isServerPaged) {
      final result = await _remote.searchLookup(kind, query);
      return switch (result) {
        ApiSuccess<PaginatedResult<CatalogLookup>>(:final data) => Right(
          LookupPage(
            items: data.items,
            totalCount: data.totalCount,
            page: data.currentPage,
            pageSize: query.pageSize,
          ),
        ),
        ApiFailure<PaginatedResult<CatalogLookup>>(:final exception) => Left(
          ExceptionMapper.map(exception),
        ),
      };
    }

    final result = await _remote.getLookupForSearch(
      kind,
      activeOnly: query.activeOnly,
    );
    return switch (result) {
      ApiSuccess<List<CatalogLookup>>(:final data) => Right(
        _localPage(data, query),
      ),
      ApiFailure<List<CatalogLookup>>(:final exception) => Left(
        ExceptionMapper.map(exception),
      ),
    };
  });

  LookupPage _localPage(List<CatalogLookup> values, LookupQuery query) {
    final needle = query.search.trim().toLowerCase();
    final filtered =
        values
            .where((item) {
              final parentMatches =
                  query.parentId == null || item.parentId == query.parentId;
              final searchMatches =
                  needle.isEmpty ||
                  item.name.toLowerCase().contains(needle) ||
                  (item.code?.toLowerCase().contains(needle) ?? false);
              return parentMatches && searchMatches;
            })
            .toList(growable: false)
          ..sort((left, right) {
            final leftOrder = left.sortOrder;
            final rightOrder = right.sortOrder;
            if (leftOrder != null && rightOrder != null) {
              final orderComparison = leftOrder.compareTo(rightOrder);
              if (orderComparison != 0) return orderComparison;
            } else if (leftOrder != null) {
              return -1;
            } else if (rightOrder != null) {
              return 1;
            }
            final nameComparison = left.name.toLowerCase().compareTo(
              right.name.toLowerCase(),
            );
            return nameComparison != 0
                ? nameComparison
                : left.id.compareTo(right.id);
          });
    final start = (query.page - 1) * query.pageSize;
    final items = start >= filtered.length
        ? <CatalogLookup>[]
        : filtered.skip(start).take(query.pageSize).toList(growable: false);
    return LookupPage(
      items: items,
      totalCount: filtered.length,
      page: query.page,
      pageSize: query.pageSize,
    );
  }
}
