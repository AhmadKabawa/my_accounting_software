import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/products_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';

class ProductsFilterBar extends StatefulWidget {
  const ProductsFilterBar({super.key, required this.query, required this.cubit});
  final ProductListQuery query;
  final ProductsListCubit cubit;

  @override
  State<ProductsFilterBar> createState() => _ProductsFilterBarState();
}

class _ProductsFilterBarState extends State<ProductsFilterBar> {
  late final Future<List<Either<Failure, List<CatalogLookup>>>> _lookups =
      Future.wait([
        sl<GetCatalogLookupUseCase>()(CatalogLookupKind.productTypes),
        sl<GetCatalogLookupUseCase>()(CatalogLookupKind.brands),
      ]);

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Either<Failure, List<CatalogLookup>>>>(
        future: _lookups,
        builder: (context, snapshot) {
          final results = snapshot.data;
          final typeResult = results == null ? null : results[0];
          final brandResult = results == null ? null : results[1];
          final types = typeResult?.fold((_) => <CatalogLookup>[], (items) => items) ?? const <CatalogLookup>[];
          final brands = brandResult?.fold((_) => <CatalogLookup>[], (items) => items) ?? const <CatalogLookup>[];
          final typeError = typeResult?.fold((failure) => failure.messageKey, (_) => null);
          final brandError = brandResult?.fold((failure) => failure.messageKey, (_) => null);
          return FilterBar(
            searchHintKey: ProductsKeys.searchHint,
            onSearchChanged: widget.cubit.searchChanged,
            activeFilters: [
              if (widget.query.productTypeId != null)
                FilterBarFilter(id: 'productType', label: ProductsKeys.productType, value: _lookupName(types, widget.query.productTypeId) ?? '', onRemove: () => widget.cubit.setProductType(null)),
              if (widget.query.brandId != null)
                FilterBarFilter(id: 'brand', label: ProductsKeys.brand, value: _lookupName(brands, widget.query.brandId) ?? '', onRemove: () => widget.cubit.setBrand(null)),
              if (widget.query.status != ProductStatusFilter.all)
                FilterBarFilter(id: 'status', label: ProductsKeys.status, value: _filterStatusKey(widget.query.status).tr(context: context), onRemove: () => widget.cubit.setStatus(ProductStatusFilter.all)),
            ],
            onClearAll: widget.cubit.clearFilters,
            filterControls: [
              SearchableDropdown<CatalogLookup>(
                options: types,
                labelKey: ProductsKeys.productType,
                optionLabel: (option) => option.name,
                value: _lookupById(types, widget.query.productTypeId),
                loading: snapshot.connectionState != ConnectionState.done,
                errorKey: typeError ?? (snapshot.hasError ? ProductsKeys.lookupError : null),
                allOptionLabel: CatalogUiKeys.allOptions,
                onChanged: (value) => widget.cubit.setProductType(value?.id),
              ),
              SearchableDropdown<CatalogLookup>(
                options: brands,
                labelKey: ProductsKeys.brand,
                optionLabel: (option) => option.name,
                value: _lookupById(brands, widget.query.brandId),
                loading: snapshot.connectionState != ConnectionState.done,
                errorKey: brandError ?? (snapshot.hasError ? ProductsKeys.lookupError : null),
                allOptionLabel: CatalogUiKeys.allOptions,
                onChanged: (value) => widget.cubit.setBrand(value?.id),
              ),
              SearchableDropdown<ProductStatusFilter>(
                options: const [ProductStatusFilter.draft, ProductStatusFilter.published, ProductStatusFilter.archived],
                labelKey: ProductsKeys.status,
                optionLabel: (value) => _filterStatusKey(value).tr(context: context),
                value: widget.query.status == ProductStatusFilter.all ? null : widget.query.status,
                allOptionLabel: CatalogUiKeys.allOptions,
                onChanged: (value) => widget.cubit.setStatus(value ?? ProductStatusFilter.all),
              ),
            ],
          );
        },
      );

  static CatalogLookup? _lookupById(List<CatalogLookup> values, int? id) {
    if (id == null) return null;
    for (final value in values) {
      if (value.id == id) return value;
    }
    return null;
  }

  static String? _lookupName(List<CatalogLookup> values, int? id) =>
      _lookupById(values, id)?.name;
}

ProductsKeys _filterStatusKey(ProductStatusFilter status) => switch (status) {
  ProductStatusFilter.all => ProductsKeys.allStatuses,
  ProductStatusFilter.draft => ProductsKeys.draft,
  ProductStatusFilter.published => ProductsKeys.published,
  ProductStatusFilter.archived => ProductsKeys.archived,
};
