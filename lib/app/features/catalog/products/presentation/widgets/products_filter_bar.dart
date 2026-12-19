import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/product_filter_lookups_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/products_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';

abstract final class ProductsFilterControls {
  static List<Widget> controls({
    required BuildContext context,
    required ProductListQuery query,
    required ProductsListCubit cubit,
  }) {
    final lookups = context.read<ProductFilterLookupsCubit>();
    return [
      LookupPickerField(
        // The list filter must be clearable ("All"), even though the shared
        // product-details spec is intentionally non-clearable.
        spec: LookupFieldSpecs.productType.copyWith(
          clearable: true,
          clearQuickAddLabelKey: true,
        ),
        cubit: lookups.productTypePicker,
        value: query.productTypeId == null ? const [] : [query.productTypeId!],
        fallbackNames:
            query.productTypeId != null && query.productTypeLabel != null
            ? {query.productTypeId!: query.productTypeLabel!}
            : const {},
        readOnly: false,
        quickAdd: null,
        onChanged: (ids) {
          if (ids.isEmpty) {
            cubit.setProductType(null);
            return;
          }
          final id = ids.first;
          final selected = lookups.productTypePicker.resolve(id);
          cubit.setProductType(
            selected ??
                CatalogLookup(
                  id: id,
                  name:
                      query.productTypeLabel ??
                      ProductsKeys.unavailable.tr(context: context),
                ),
          );
        },
      ),
      LookupPickerField(
        spec: LookupFieldSpecs.brand.copyWith(clearQuickAddLabelKey: true),
        cubit: lookups.brandPicker,
        value: query.brandId == null ? const [] : [query.brandId!],
        fallbackNames: query.brandId != null && query.brandLabel != null
            ? {query.brandId!: query.brandLabel!}
            : const {},
        readOnly: false,
        quickAdd: null,
        onChanged: (ids) {
          if (ids.isEmpty) {
            cubit.setBrand(null);
            return;
          }
          final id = ids.first;
          final selected = lookups.brandPicker.resolve(id);
          cubit.setBrand(
            selected ??
                CatalogLookup(
                  id: id,
                  name:
                      query.brandLabel ??
                      ProductsKeys.unavailable.tr(context: context),
                ),
          );
        },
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
  }

  static ProductsKeys _filterStatusKey(ProductStatusFilter status) =>
      switch (status) {
        ProductStatusFilter.all => ProductsKeys.allStatuses,
        ProductStatusFilter.draft => ProductsKeys.draft,
        ProductStatusFilter.published => ProductsKeys.published,
        ProductStatusFilter.archived => ProductsKeys.archived,
      };
}
