import 'package:dartz/dartz.dart' show Either;
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/products_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';

class ProductsFilterControls extends StatefulWidget {
  const ProductsFilterControls({
    super.key,
    required this.query,
    required this.cubit,
  });
  final ProductListQuery query;
  final ProductsListCubit cubit;

  @override
  State<ProductsFilterControls> createState() => _ProductsFilterControlsState();
}

class _ProductsFilterControlsState extends State<ProductsFilterControls> {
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
          final types =
              typeResult?.fold((_) => <CatalogLookup>[], (items) => items) ??
              const <CatalogLookup>[];
          final brands =
              brandResult?.fold((_) => <CatalogLookup>[], (items) => items) ??
              const <CatalogLookup>[];
          final typeError = typeResult?.fold(
            (failure) => failure.messageKey,
            (_) => null,
          );
          final brandError = brandResult?.fold(
            (failure) => failure.messageKey,
            (_) => null,
          );
          return Wrap(
            spacing: context.ui.spacing.value(AppSpacing.sm),
            runSpacing: context.ui.spacing.value(AppSpacing.sm),
            children: [
              SearchableDropdown<CatalogLookup>(
                options: types,
                labelKey: ProductsKeys.productType,
                optionLabel: (option) => option.name,
                value: _lookupById(types, widget.query.productTypeId),
                loading: snapshot.connectionState != ConnectionState.done,
                errorKey:
                    typeError ??
                    (snapshot.hasError ? ProductsKeys.lookupError : null),
                allOptionLabel: CatalogUiKeys.allOptions,
                onChanged: widget.cubit.setProductType,
              ),
              SearchableDropdown<CatalogLookup>(
                options: brands,
                labelKey: ProductsKeys.brand,
                optionLabel: (option) => option.name,
                value: _lookupById(brands, widget.query.brandId),
                loading: snapshot.connectionState != ConnectionState.done,
                errorKey:
                    brandError ??
                    (snapshot.hasError ? ProductsKeys.lookupError : null),
                allOptionLabel: CatalogUiKeys.allOptions,
                onChanged: widget.cubit.setBrand,
              ),
              SearchableDropdown<ProductStatusFilter>(
                options: const [
                  ProductStatusFilter.draft,
                  ProductStatusFilter.published,
                  ProductStatusFilter.archived,
                ],
                labelKey: ProductsKeys.status,
                optionLabel: (value) =>
                    _filterStatusKey(value).tr(context: context),
                value: widget.query.status == ProductStatusFilter.all
                    ? null
                    : widget.query.status,
                allOptionLabel: CatalogUiKeys.allOptions,
                onChanged: (value) =>
                    widget.cubit.setStatus(value ?? ProductStatusFilter.all),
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
}

ProductsKeys _filterStatusKey(ProductStatusFilter status) => switch (status) {
  ProductStatusFilter.all => ProductsKeys.allStatuses,
  ProductStatusFilter.draft => ProductsKeys.draft,
  ProductStatusFilter.published => ProductsKeys.published,
  ProductStatusFilter.archived => ProductsKeys.archived,
};
