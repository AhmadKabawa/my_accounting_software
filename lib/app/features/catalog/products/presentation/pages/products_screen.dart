import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/products_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';

class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<ProductsListCubit>()..load(),
    child: const _ProductsBody(),
  );
}

class _ProductsBody extends StatelessWidget {
  const _ProductsBody();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ProductsListCubit, PagedListState<Product, ProductListQuery>>(
        builder: (context, state) {
          final cubit = context.read<ProductsListCubit>();
          final page = state.result;
          final rows = page?.items ?? const <Product>[];
          return AppPageBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppPageHeader(
                  titleKey: ProductsKeys.title,
                  count: page?.totalCount,
                  breadcrumb: AppBreadcrumb(items: [
                    AppBreadcrumbItem(label: NavKeys.catalog),
                    const AppBreadcrumbItem(label: ProductsKeys.title),
                  ]),
                ),
                _ProductsFilters(query: state.query, cubit: cubit),
                context.ui.spacing.gap(AppSpacing.md),
                AppDataView<Product>(
                  columns: [
                    DataTableColumn(
                      labelKey: ProductsKeys.name,
                      sortKey: 'name',
                      priority: DataTableColumnPriority.primary,
                      flex: 3,
                      cellBuilder: (_, item) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText.raw(item.name, maxLines: 2),
                          if (item.modelCode != null)
                            AppText.raw(item.modelCode!, type: AppTextType.labelSmall),
                        ],
                      ),
                    ),
                    DataTableColumn(
                      labelKey: ProductsKeys.status,
                      cellBuilder: (_, item) => AppBadge(
                        label: _statusKey(item.status),
                        tone: _statusTone(item.status),
                      ),
                    ),
                    DataTableColumn(
                      labelKey: ProductsKeys.brand,
                      cellBuilder: (_, item) => AppText.raw(item.brandName ?? ''),
                    ),
                    DataTableColumn(
                      labelKey: ProductsKeys.productType,
                      priority: DataTableColumnPriority.hiddenOnMobile,
                      cellBuilder: (_, item) => AppText.raw(item.productTypeName ?? ''),
                    ),
                    DataTableColumn(
                      labelKey: ProductsKeys.category,
                      priority: DataTableColumnPriority.hiddenOnMobile,
                      cellBuilder: (_, item) => AppText.raw(item.primaryCategoryName ?? ''),
                    ),
                    DataTableColumn(
                      labelKey: ProductsKeys.variants,
                      numeric: true,
                      cellBuilder: (_, item) => AppText.raw(item.variantCount?.toString() ?? ''),
                    ),
                  ],
                  rows: rows,
                  rowId: (item) => item.id,
                  cardBuilder: (_, item) => _ProductCard(item),
                  loading: state.isInitialLoading,
                  refreshing: state.isRefreshing,
                  errorKey: state.failure?.messageKey,
                  onRetry: cubit.refresh,
                  page: state.query.page,
                  pageSize: state.query.pageSize,
                  totalCount: page?.totalCount ?? 0,
                  onPageChanged: cubit.setPage,
                  hasMore: state.query.page * state.query.pageSize < (page?.totalCount ?? 0),
                  sortKey: state.query.sortField.name,
                  sortAscending: state.query.sortAscending,
                  onSort: (sort) {
                    final field = ProductSortField.values.firstWhere(
                      (field) => field.name == sort.key,
                      orElse: () => ProductSortField.name,
                    );
                    cubit.setSort(field, sort.ascending);
                  },
                  emptyState: AppEmptyState(
                    icon: AppIcons.brands,
                    titleKey: state.query.hasActiveFilters ? ProductsKeys.noResults : ProductsKeys.empty,
                    descriptionKey: state.query.hasActiveFilters
                        ? ProductsKeys.noResultsDescription
                        : ProductsKeys.emptyDescription,
                  ),
                ),
              ],
            ),
          );
        },
      );
}

class _ProductsFilters extends StatefulWidget {
  const _ProductsFilters({required this.query, required this.cubit});

  final ProductListQuery query;
  final ProductsListCubit cubit;

  @override
  State<_ProductsFilters> createState() => _ProductsFiltersState();
}

class _ProductsFiltersState extends State<_ProductsFilters> {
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
          final activeFilters = <FilterBarFilter>[
            if (widget.query.productTypeId != null)
              FilterBarFilter(
                id: 'productType',
                label: ProductsKeys.productType,
                value: _lookupName(types, widget.query.productTypeId) ?? '',
                onRemove: () => widget.cubit.setProductType(null),
              ),
            if (widget.query.brandId != null)
              FilterBarFilter(
                id: 'brand',
                label: ProductsKeys.brand,
                value: _lookupName(brands, widget.query.brandId) ?? '',
                onRemove: () => widget.cubit.setBrand(null),
              ),
            if (widget.query.status != ProductStatusFilter.all)
              FilterBarFilter(
                id: 'status',
                label: ProductsKeys.status,
                value: _filterStatusKey(widget.query.status).tr(context: context),
                onRemove: () => widget.cubit.setStatus(ProductStatusFilter.all),
              ),
          ];
          return FilterBar(
            searchHintKey: ProductsKeys.searchHint,
            onSearchChanged: widget.cubit.searchChanged,
            activeFilters: activeFilters,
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
                options: const [
                  ProductStatusFilter.draft,
                  ProductStatusFilter.published,
                  ProductStatusFilter.archived,
                ],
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

class _ProductCard extends StatelessWidget {
  const _ProductCard(this.product);
  final Product product;

  @override
  Widget build(BuildContext context) => Padding(
    padding: context.ui.padding.all(AppSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText.raw(product.name, type: AppTextType.titleSmall),
        if (product.modelCode != null) AppText.raw(product.modelCode!),
        AppText.raw(product.brandName ?? ''),
        AppBadge(label: _statusKey(product.status), tone: _statusTone(product.status)),
      ],
    ),
  );
}

ProductsKeys _filterStatusKey(ProductStatusFilter status) => switch (status) {
  ProductStatusFilter.all => ProductsKeys.allStatuses,
  ProductStatusFilter.draft => ProductsKeys.draft,
  ProductStatusFilter.published => ProductsKeys.published,
  ProductStatusFilter.archived => ProductsKeys.archived,
};

ProductsKeys _statusKey(ProductStatus status) => switch (status) {
  ProductStatus.draft => ProductsKeys.draft,
  ProductStatus.published => ProductsKeys.published,
  ProductStatus.archived => ProductsKeys.archived,
};

AppBadgeTone _statusTone(ProductStatus status) => switch (status) {
  ProductStatus.draft => AppBadgeTone.warning,
  ProductStatus.published => AppBadgeTone.success,
  ProductStatus.archived => AppBadgeTone.neutral,
};
