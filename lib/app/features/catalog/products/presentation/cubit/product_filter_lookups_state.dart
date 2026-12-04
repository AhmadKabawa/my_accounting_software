import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class ProductFilterLookupsState extends Equatable {
  const ProductFilterLookupsState({
    this.loading = false,
    this.productTypes = const [],
    this.brands = const [],
    this.productTypeError,
    this.brandError,
  });

  final bool loading;
  final List<CatalogLookup> productTypes;
  final List<CatalogLookup> brands;
  final AppKey? productTypeError;
  final AppKey? brandError;

  ProductFilterLookupsState copyWith({
    bool? loading,
    List<CatalogLookup>? productTypes,
    List<CatalogLookup>? brands,
    AppKey? productTypeError,
    AppKey? brandError,
    bool clearProductTypeError = false,
    bool clearBrandError = false,
  }) => ProductFilterLookupsState(
    loading: loading ?? this.loading,
    productTypes: productTypes ?? this.productTypes,
    brands: brands ?? this.brands,
    productTypeError: clearProductTypeError
        ? null
        : productTypeError ?? this.productTypeError,
    brandError: clearBrandError ? null : brandError ?? this.brandError,
  );

  @override
  List<Object?> get props => [
    loading,
    productTypes,
    brands,
    productTypeError,
    brandError,
  ];
}
