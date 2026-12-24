import 'package:accounting_software/app/features/catalog/shared/domain/product_rollup_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_state.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_products_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';

class ProductsListCubit
    extends PagedListCubit<Product, ProductListQuery, PagedMutationKind> {
  ProductsListCubit({
    required GetProductsUseCase getProducts,
    required super.flashMessages,
    required ProductListQuery initialQuery,
    this.loadRollups,
  }) : _getProducts = getProducts,
       super(initialQuery: initialQuery);
  final GetProductsUseCase _getProducts;
  final Future<Either<Failure, List<ProductRollup>>> Function(List<int> ids)?
  loadRollups;
  @override
  Future<Either<Failure, PagedResult<Product>>> fetch(
    ProductListQuery query,
  ) async {
    final result = await _getProducts(query);
    final loader = loadRollups;
    if (loader == null) return result;
    return result.fold<Future<Either<Failure, PagedResult<Product>>>>(
      (failure) async => Left(failure),
      (page) async {
        if (page.items.isEmpty) return Right(page);
        final aggregates = await loader(
          page.items.map((row) => row.id).toList(),
        );
        return aggregates.fold<Either<Failure, PagedResult<Product>>>(
          (_) => Right(
            page.copyWith(
              items: [
                for (final row in page.items)
                  row.withRollups(const [], unavailable: true),
              ],
            ),
          ),
          (rollups) {
            final byProduct = <int, List<ProductRollup>>{};
            for (final aggregate in rollups) {
              byProduct
                  .putIfAbsent(aggregate.productId, () => [])
                  .add(aggregate);
            }
            return Right(
              page.copyWith(
                items: [
                  for (final row in page.items)
                    row.withRollups(byProduct[row.id] ?? const []),
                ],
              ),
            );
          },
        );
      },
    );
  }

  final _rollupRevisions = <int, int>{};

  /// Price/cost changes need fresh server facts for this product only.
  /// Do not touch paging, selection, scroll or other rows' identities.
  Future<void> refreshProductRollups(int productId) async {
    final loader = loadRollups;
    final original = state.result?.items
        .where((row) => row.id == productId)
        .firstOrNull;
    if (loader == null || original == null ||
        state.status != PagedListStatus.ready) {
      return;
    }
    final query = state.query;
    final revision = (_rollupRevisions[productId] ?? 0) + 1;
    _rollupRevisions[productId] = revision;
    final response = await loader([productId]);
    if (isClosed || state.query != query ||
        state.status != PagedListStatus.ready ||
        _rollupRevisions[productId] != revision) {
      return;
    }
    final page = state.result;
    if (page == null || !page.items.any((row) => identical(row, original))) {
      return;
    }
    final updated = response.fold(
      (_) => original.withRollups(const [], unavailable: true),
      (rows) => original.withRollups(
        rows.where((row) => row.productId == productId).toList(),
      ),
    );
    emit(state.copyWith(
      result: page.copyWith(items: [
        for (final row in page.items)
          identical(row, original) ? updated : row,
      ]),
    ));
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(Product item) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => ProductsKeys.deleted;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
  Future<void> setStatus(ProductStatusFilter status) =>
      applyQueryAndLoad(state.query.copyWith(status: status, page: 1));
  Future<void> setProductType(CatalogLookup? lookup) => applyQueryAndLoad(
    state.query.copyWith(
      productTypeId: lookup?.id,
      productTypeLabel: lookup?.name,
      clearProductType: lookup == null,
      page: 1,
    ),
  );
  Future<void> setBrand(CatalogLookup? lookup) => applyQueryAndLoad(
    state.query.copyWith(
      brandId: lookup?.id,
      brandLabel: lookup?.name,
      clearBrand: lookup == null,
      page: 1,
    ),
  );
  Future<void> setPageSize(int pageSize) => applyQueryAndLoad(
    state.query.copyWith(page: AppConfig.defaultPage, pageSize: pageSize),
  );
  Future<void> setSort(ProductSortField field, bool ascending) =>
      applyQueryAndLoad(
        state.query.copyWith(
          sortField: field,
          sortAscending: ascending,
          page: 1,
        ),
      );
}
