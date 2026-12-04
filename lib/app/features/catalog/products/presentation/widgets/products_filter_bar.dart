import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/product_filter_lookups_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/product_filter_lookups_state.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/products_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';

abstract final class ProductsFilterControls {
  static List<Widget> controls({
    required BuildContext context,
    required ProductListQuery query,
    required ProductsListCubit cubit,
  }) => [
    BlocBuilder<ProductFilterLookupsCubit, ProductFilterLookupsState>(
      builder: (context, lookups) => SearchableDropdown<CatalogLookup>(
        options: lookups.productTypes,
        labelKey: ProductsKeys.productType,
        optionLabel: (option) => option.name,
        value: _lookupById(lookups.productTypes, query.productTypeId),
        loading: lookups.loading,
        errorKey: lookups.productTypeError,
        onRetry: context.read<ProductFilterLookupsCubit>().retry,
        onChanged: cubit.setProductType,
        mode: SearchableDropdownMode.panel,
      ),
    ),
    BlocBuilder<ProductFilterLookupsCubit, ProductFilterLookupsState>(
      builder: (context, lookups) => SearchableDropdown<CatalogLookup>(
        options: lookups.brands,
        labelKey: ProductsKeys.brand,
        optionLabel: (option) => option.name,
        value:
            _lookupById(lookups.brands, query.brandId) ??
            (query.brandId == null
                ? null
                : CatalogLookup(
                    id: query.brandId!,
                    name:
                        query.brandLabel ??
                        ProductsKeys.unavailable.tr(context: context),
                  )),
        loading: lookups.brandsLoading,
        errorKey: lookups.brandError,
        onRetry: context.read<ProductFilterLookupsCubit>().retry,
        onChanged: cubit.setBrand,
        onQueryChanged: context.read<ProductFilterLookupsCubit>().searchBrands,
        filterLocally: false,
        searchable: true,
        mode: SearchableDropdownMode.panel,
      ),
    ),
    SearchableDropdown<ProductStatusFilter>(
      options: const [
        ProductStatusFilter.draft,
        ProductStatusFilter.published,
        ProductStatusFilter.archived,
      ],
      labelKey: ProductsKeys.status,
      optionLabel: (value) => _filterStatusKey(value).tr(context: context),
      value: query.status == ProductStatusFilter.all ? null : query.status,
      allOptionLabel: ProductsKeys.allStatuses,
      onChanged: (value) => cubit.setStatus(value ?? ProductStatusFilter.all),
      mode: SearchableDropdownMode.panel,
      searchable: true,
    ),
  ];

  static CatalogLookup? _lookupById(List<CatalogLookup> values, int? id) {
    if (id == null) return null;
    for (final value in values) {
      if (value.id == id) return value;
    }
    return null;
  }

  static ProductsKeys _filterStatusKey(ProductStatusFilter status) =>
      switch (status) {
        ProductStatusFilter.all => ProductsKeys.allStatuses,
        ProductStatusFilter.draft => ProductsKeys.draft,
        ProductStatusFilter.published => ProductsKeys.published,
        ProductStatusFilter.archived => ProductsKeys.archived,
      };
}
