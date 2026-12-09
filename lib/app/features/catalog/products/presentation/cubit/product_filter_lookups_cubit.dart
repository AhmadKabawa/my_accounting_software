import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/base_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/product_filter_lookups_state.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';

/// Owns the lookup pickers used by the product list filters.
///
/// Product types are loaded as a bounded lookup; brands use the shared
/// server-paged picker so searching and paging stay on the server.
class ProductFilterLookupsCubit
    extends BaseCubit<ProductFilterLookupsState, Never> {
  ProductFilterLookupsCubit({
    required GetCatalogLookupUseCase getLookup,
    required SearchCatalogLookupUseCase searchLookup,
  }) : _getLookup = getLookup,
       _searchLookup = searchLookup,
       super(const ProductFilterLookupsState()) {
    productTypePicker = LookupPickerCubit(
      searchLookup: searchLookup,
      getLookup: getLookup,
      kind: CatalogLookupKind.productTypes,
    );
    brandPicker = LookupPickerCubit(
      searchLookup: searchLookup,
      getLookup: getLookup,
      kind: CatalogLookupKind.brands,
    );
  }

  final GetCatalogLookupUseCase _getLookup;
  final SearchCatalogLookupUseCase _searchLookup;
  late final LookupPickerCubit productTypePicker;
  late final LookupPickerCubit brandPicker;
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
      await Future.wait([
        force ? productTypePicker.refresh() : productTypePicker.load(),
        force ? brandPicker.refresh() : brandPicker.load(),
      ]);
      if (isClosed || version != _loadVersion) return;
      final brandResultIsCurrent = brandVersionAtStart == _brandRequestVersion;
      _emitPickerSnapshot(
        brandsLoading: brandResultIsCurrent ? false : state.brandsLoading,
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
      await brandPicker.applyQuery(search: search);
      if (isClosed || version != _brandRequestVersion) return;
      _emitPickerSnapshot();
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

  Future<void> retry() async {
    if (isClosed) return;
    final version = ++_loadVersion;
    emit(
      state.copyWith(
        loading: true,
        brandsLoading: true,
        clearProductTypeError: true,
        clearBrandError: true,
      ),
    );
    try {
      await Future.wait([productTypePicker.retry(), brandPicker.retry()]);
      if (isClosed || version != _loadVersion) return;
      _emitPickerSnapshot();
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
    }
  }

  void _emitPickerSnapshot({bool brandsLoading = false}) {
    final typeState = productTypePicker.state;
    final brandState = brandPicker.state;
    emit(
      ProductFilterLookupsState(
        loading: false,
        brandsLoading: brandsLoading,
        productTypes: typeState.items,
        brands: brandState.items,
        productTypeError: typeState.status.name == 'error'
            ? typeState.failure?.messageKey ?? ProductsKeys.lookupError
            : null,
        brandError: brandState.status.name == 'error'
            ? brandState.failure?.messageKey ?? ProductsKeys.lookupError
            : null,
      ),
    );
  }

  @override
  Future<void> close() async {
    _loadVersion++;
    _brandRequestVersion++;
    await productTypePicker.close();
    await brandPicker.close();
    await super.close();
  }
}
