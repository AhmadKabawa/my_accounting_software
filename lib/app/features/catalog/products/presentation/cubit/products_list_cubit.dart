import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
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
  }) : _getProducts = getProducts,
       super(initialQuery: initialQuery);
  final GetProductsUseCase _getProducts;
  @override
  Future<Either<Failure, PagedResult<Product>>> fetch(
    ProductListQuery query,
  ) async => (await _getProducts(query)).map((page) => page);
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
