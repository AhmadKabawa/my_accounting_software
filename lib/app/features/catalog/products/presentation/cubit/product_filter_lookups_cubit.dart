import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/base_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/product_filter_lookups_state.dart';

class ProductFilterLookupsCubit
    extends BaseCubit<ProductFilterLookupsState, Never> {
  ProductFilterLookupsCubit({
    required GetCatalogLookupUseCase getLookup,
    required SearchCatalogLookupUseCase searchLookup,
  }) : _getLookup = getLookup,
       _searchLookup = searchLookup,
       super(const ProductFilterLookupsState());

  final GetCatalogLookupUseCase _getLookup;
  final SearchCatalogLookupUseCase _searchLookup;
  bool _loaded = false;
  int _requestVersion = 0;

  Future<void> load({bool force = false}) async {
    if (isClosed || (state.loading && !force) || (_loaded && !force)) return;
    final version = ++_requestVersion;
    emit(
      state.copyWith(
        loading: true,
        clearProductTypeError: true,
        clearBrandError: true,
      ),
    );

    final typeFuture = _getLookup(CatalogLookupKind.productTypes);
    final brandFuture = _searchLookup(
      CatalogLookupKind.brands,
      const LookupQuery(),
    );
    final typeResult = await typeFuture;
    final brandResult = await brandFuture;
    if (isClosed || version != _requestVersion) return;

    final types = typeResult.fold<List<CatalogLookup>>(
      (_) => const [],
      (items) => items,
    );
    final brands = brandResult.fold<List<CatalogLookup>>(
      (_) => const [],
      (page) => page.items,
    );
    final typeError = typeResult.fold<AppKey?>(
      (failure) => failure.messageKey,
      (_) => null,
    );
    final brandError = brandResult.fold<AppKey?>(
      (failure) => failure.messageKey,
      (_) => null,
    );

    emit(
      ProductFilterLookupsState(
        loading: false,
        productTypes: types,
        brands: brands,
        productTypeError: typeError,
        brandError: brandError,
      ),
    );
    _loaded = true;
  }

  Future<void> searchBrands(String search) async {
    if (isClosed) return;
    final version = ++_requestVersion;
    emit(
      state.copyWith(
        loading: true,
        clearBrandError: true,
      ),
    );
    final result = await _searchLookup(
      CatalogLookupKind.brands,
      LookupQuery(search: search),
    );
    if (isClosed || version != _requestVersion) return;
    emit(
      state.copyWith(
        loading: false,
        brands: result.fold((_) => const [], (page) => page.items),
        brandError: result.fold<AppKey?>(
          (failure) => failure.messageKey,
          (_) => null,
        ),
      ),
    );
  }

  Future<void> retry() => load(force: true);

  @override
  Future<void> close() {
    _requestVersion++;
    return super.close();
  }
}
