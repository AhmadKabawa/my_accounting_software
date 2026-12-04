import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/base_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/product_filter_lookups_state.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';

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
  int _loadVersion = 0;
  int _brandRequestVersion = 0;

  Future<void> load({bool force = false}) async {
    if (isClosed || (state.loading && !force) || (_loaded && !force)) return;
    final version = ++_loadVersion;
    final brandVersionAtStart = _brandRequestVersion;
    emit(
      state.copyWith(
        loading: true,
        brandsLoading: true,
        clearProductTypeError: true,
        clearBrandError: true,
      ),
    );

    try {
      final typeFuture = _getLookup(CatalogLookupKind.productTypes);
      final brandFuture = _searchLookup(
        CatalogLookupKind.brands,
        const LookupQuery(),
      );
      final typeResult = await typeFuture;
      final brandResult = await brandFuture;
      if (isClosed || version != _loadVersion) return;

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
      final brandResultIsCurrent = brandVersionAtStart == _brandRequestVersion;

      emit(
        ProductFilterLookupsState(
          loading: false,
          brandsLoading: brandResultIsCurrent ? false : state.brandsLoading,
          productTypes: types,
          brands: brandResultIsCurrent ? brands : state.brands,
          productTypeError: typeError,
          brandError: brandResultIsCurrent ? brandError : state.brandError,
        ),
      );
      _loaded = true;
    } catch (_) {
      if (isClosed || version != _loadVersion) return;
      emit(
        state.copyWith(
          loading: false,
          brandsLoading: false,
          productTypeError: ProductsKeys.lookupError,
          brandError: ProductsKeys.lookupError,
        ),
      );
      _loaded = true;
    }

  }

  Future<void> searchBrands(String search) async {
    if (isClosed) return;
    final version = ++_brandRequestVersion;
    emit(state.copyWith(brandsLoading: true, clearBrandError: true));
    try {
      final result = await _searchLookup(
        CatalogLookupKind.brands,
        LookupQuery(search: search),
      );
      if (isClosed || version != _brandRequestVersion) return;
      emit(
        state.copyWith(
          brandsLoading: false,
          brands: result.fold((_) => const [], (page) => page.items),
          brandError: result.fold<AppKey?>(
            (failure) => failure.messageKey,
            (_) => null,
          ),
        ),
      );
    } catch (_) {
      if (isClosed || version != _brandRequestVersion) return;
      emit(
        state.copyWith(
          brandsLoading: false,
          brandError: ProductsKeys.lookupError,
        ),
      );
    }
  }

  Future<void> retry() => load(force: true);

  @override
  Future<void> close() {
    _loadVersion++;
    _brandRequestVersion++;
    return super.close();
  }
}
