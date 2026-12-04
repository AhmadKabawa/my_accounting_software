import 'package:accounting_software/app/core/presentation/state_management/base_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_products_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/product_catalog_stats_state.dart';

class ProductCatalogStatsCubit
    extends BaseCubit<ProductCatalogStatsState, Never> {
  ProductCatalogStatsCubit({required GetProductsUseCase getProducts})
    : _getProducts = getProducts,
      super(const ProductCatalogStatsState());

  final GetProductsUseCase _getProducts;
  int _requestVersion = 0;

  Future<void> load() async {
    if (isClosed) return;
    final version = ++_requestVersion;
    emit(const ProductCatalogStatsState(loading: true));
    const statuses = [
      ProductStatusFilter.all,
      ProductStatusFilter.draft,
      ProductStatusFilter.published,
      ProductStatusFilter.archived,
    ];
    try {
      final results = await Future.wait(
        statuses.map(
          (status) =>
              _getProducts(ProductListQuery(status: status, pageSize: 1)),
        ),
      );
      if (isClosed || version != _requestVersion) return;
      final counts = results
          .map(
            (result) =>
                result.fold<int?>((_) => null, (page) => page.totalCount),
          )
          .toList(growable: false);
      emit(
        ProductCatalogStatsState(
          loading: false,
          total: counts[0],
          drafts: counts[1],
          published: counts[2],
          archived: counts[3],
          hasError: counts.any((count) => count == null),
        ),
      );
    } catch (_) {
      if (isClosed || version != _requestVersion) return;
      emit(const ProductCatalogStatsState(loading: false, hasError: true));
    }

  }

  @override
  Future<void> close() {
    _requestVersion++;
    return super.close();
  }
}
