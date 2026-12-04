import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/product_filter_lookups_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/product_catalog_stats_cubit.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_bulk_action_bar/bulk_action_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/products_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/product_card.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/product_primary_image.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/product_status_badge.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/products_filter_bar.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/product_catalog_stats.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';

class ProductsScreen extends StatelessWidget {
  const ProductsScreen({
    super.key,
    this.initialQuery = const ProductListQuery(),
  });

  final ProductListQuery initialQuery;

  CrudListConfig<
    Product,
    ProductListQuery,
    ProductsListCubit,
    PagedMutationKind
  >
  _config(ProductListQuery query) =>
      CrudListConfig<
        Product,
        ProductListQuery,
        ProductsListCubit,
        PagedMutationKind
      >(
        screenId: 'catalog_products',
        titleKey: ProductsKeys.title,
        manageAccess: const Permission('catalog.manage'),
        searchHintKey: ProductsKeys.searchHint,
        addLabelKey: ProductsKeys.add,
        onAdd: (context) => context.push(ProductsRoutes.newProduct.path),
        viewModes: [AppViewMode.table, AppViewMode.cards, AppViewMode.grid],
        createCubit: () => sl<ProductsListCubit>(param1: query),
        onPageSizeChanged: (cubit, pageSize) => cubit.setPageSize(pageSize),
        onQueryChanged: (context, nextQuery) {
          final currentUri = GoRouterState.of(context).uri;
          final nextUri = currentUri.replace(
            queryParameters: ProductsRoutes.queryParameters(nextQuery),
          );
          if (nextUri != currentUri) {
            GoRouter.of(context).replace(nextUri.toString());
          }
        },
        rowId: (product) => product.id,
        itemLabel: (product) => product.name,
        sort: CrudSortConfig<ProductListQuery, ProductsListCubit>(
          options: const [
            FilterBarSortOption(key: 'name', label: ProductsKeys.productName),
            FilterBarSortOption(
              key: 'createdAt',
              label: ProductsKeys.sortByCreated,
            ),
            FilterBarSortOption(
              key: 'updatedAt',
              label: ProductsKeys.sortByUpdated,
            ),
          ],
          current: (query) => [
            FilterBarSort(query.sortField.name, query.sortAscending),
          ],
          tableKey: (query) => switch (query.sortField) {
            ProductSortField.name => 'name',
            ProductSortField.createdAt => 'createdAt',
            ProductSortField.updatedAt => 'updatedAt',
          },
          tableAscending: (query) => query.sortAscending,
          apply: (cubit, sorts) {
            if (sorts.isEmpty) {
              return;
            }
            final sort = sorts.first;
            final field = ProductSortField.values.firstWhere(
              (value) => value.name == sort.key,
              orElse: () => ProductSortField.name,
            );
            cubit.setSort(field, sort.ascending);
          },
          applyTable: (cubit, sort) {
            final field = switch (sort.key) {
              'createdAt' => ProductSortField.createdAt,
              'updatedAt' => ProductSortField.updatedAt,
              _ => ProductSortField.name,
            };
            cubit.setSort(field, sort.ascending);
          },
        ),
        filterControls: (slot) => ProductsFilterControls.controls(
          context: slot.context,
          query: slot.state.query,
          cubit: slot.cubit,
        ),
        providersWrapper: (child) => MultiBlocProvider(
          providers: [
            BlocProvider<ProductFilterLookupsCubit>(
              create: (_) => sl<ProductFilterLookupsCubit>()..load(),
            ),
            BlocProvider<ProductCatalogStatsCubit>(
              create: (_) => sl<ProductCatalogStatsCubit>()..load(),
            ),
          ],
          child: child,
        ),
        statsBuilder: (_) => const ProductCatalogStats(),
        activeFilters: (slot) => [
          if (slot.state.query.productTypeId != null)
            FilterBarFilter(
              id: 'productType',
              label: ProductsKeys.productType,
              value:
                  slot.state.query.productTypeLabel ??
                  ProductsKeys.unavailable.tr(context: slot.context),
              onRemove: () => slot.cubit.setProductType(null),
            ),
          if (slot.state.query.brandId != null)
            FilterBarFilter(
              id: 'brand',
              label: ProductsKeys.brand,
              value:
                  slot.state.query.brandLabel ??
                  ProductsKeys.unavailable.tr(context: slot.context),
              onRemove: () => slot.cubit.setBrand(null),
            ),
          if (slot.state.query.status != ProductStatusFilter.all)
            FilterBarFilter(
              id: 'status',
              label: ProductsKeys.status,
              value: _productFilterStatusKey(
                slot.state.query.status,
              ).tr(context: slot.context),
              onRemove: () => slot.cubit.setStatus(ProductStatusFilter.all),
            ),
        ],
        breadcrumb: (_) => AppBreadcrumb(
          items: [
            AppBreadcrumbItem(label: NavKeys.catalog),
            const AppBreadcrumbItem(label: ProductsKeys.title),
          ],
        ),
        dataSection: (data) =>
            CrudDataSection<Product, ProductListQuery, ProductsListCubit>(
              data: data,
              columns: [
                DataTableColumn(
                  labelKey: ProductsKeys.productName,
                  sortKey: 'name',
                  priority: DataTableColumnPriority.primary,
                  flex: 3,
                  cellBuilder: (context, item) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ProductPrimaryImage(item.primaryImageUrl),
                          context.ui.spacing.gap(
                            AppSpacing.sm,
                            axis: Axis.horizontal,
                          ),
                          Expanded(child: AppText.raw(item.name, maxLines: 2)),
                        ],
                      ),
                      if (item.modelCode case final modelCode?)
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: AppText.raw(
                            '${ProductsKeys.modelCode.tr(context: context)}: $modelCode',
                            type: AppTextType.labelSmall,
                          ),
                        ),
                    ],
                  ),
                ),
                DataTableColumn(
                  labelKey: ProductsKeys.status,
                  cellBuilder: (_, item) => ProductStatusBadge(item.status),
                ),
                DataTableColumn(
                  labelKey: ProductsKeys.brand,
                  cellBuilder: (context, item) => AppText.raw(
                    item.brandName ??
                        ProductsKeys.unavailable.tr(context: context),
                  ),
                ),
                DataTableColumn(
                  labelKey: ProductsKeys.productType,
                  priority: DataTableColumnPriority.hiddenOnMobile,
                  cellBuilder: (context, item) => AppText.raw(
                    item.productTypeName ??
                        ProductsKeys.unavailable.tr(context: context),
                  ),
                ),
                DataTableColumn(
                  labelKey: ProductsKeys.category,
                  priority: DataTableColumnPriority.hiddenOnMobile,
                  cellBuilder: (context, item) => AppText.raw(
                    item.primaryCategoryName ??
                        ProductsKeys.unavailable.tr(context: context),
                  ),
                ),
                DataTableColumn(
                  labelKey: ProductsKeys.createdAt,
                  sortKey: 'createdAt',
                  priority: DataTableColumnPriority.hiddenOnMobile,
                  cellBuilder: (context, item) => AppText.raw(
                    _dateLabel(
                      item.createdAt,
                      ProductsKeys.unavailable.tr(context: context),
                    ),
                  ),
                ),
                DataTableColumn(
                  labelKey: ProductsKeys.updatedAt,
                  sortKey: 'updatedAt',
                  priority: DataTableColumnPriority.hiddenOnMobile,
                  cellBuilder: (context, item) => AppText.raw(
                    _dateLabel(
                      item.updatedAt,
                      ProductsKeys.unavailable.tr(context: context),
                    ),
                  ),
                ),
                DataTableColumn(
                  labelKey: ProductsKeys.variants,
                  numeric: true,
                  cellBuilder: (context, item) => AppText.raw(
                    ProductsKeys.variantCountLabel.tr(
                      context: context,
                      namedArgs: {
                        'count':
                            item.variantCount?.toString() ??
                            ProductsKeys.unavailable.tr(context: context),
                      },
                    ),
                  ),
                ),
              ],
              labels: const CrudLabels(edit: ProductsKeys.productName),
              cardBuilder: (_, item) => ProductCard(item),
              gridBuilder: (_, item) => ProductCard(item),
              extraRowActions: (context, product) => [
                AppRowAction(
                  icon: AppIcons.visibility,
                  labelKey: ProductsKeys.viewDetails,
                  onPressed: () => context.push(
                    ProductsRoutes.productDetailsPath(product.id),
                  ),
                ),
                AppRowAction(
                  icon: AppIcons.copy,
                  labelKey: ProductsKeys.copyProduct,
                  onPressed: () =>
                      Clipboard.setData(ClipboardData(text: product.name)),
                ),
              ],
              icon: AppIcons.products,
              emptyTitleKey: ProductsKeys.empty,
              emptyDescriptionKey: ProductsKeys.emptyDescription,
              noResultsTitleKey: ProductsKeys.noResults,
              noResultsDescriptionKey: ProductsKeys.noResultsDescription,
              onRowTap: (product) {
                final rowContext = data.context;
                if (rowContext != null) {
                  rowContext.push(
                    ProductsRoutes.productDetailsPath(product.id),
                  );
                }
              },
            ),
        extraBulkActions: (_, selected) => [
          BulkAction(
            labelKey: ProductsKeys.copySelected,
            icon: AppIcons.copy,
            permission: const Permission('catalog.manage'),
            onRun: () => Clipboard.setData(
              ClipboardData(
                text: selected.map((product) => product.name).join('\n'),
              ),
            ),
          ),
        ],
        capabilities: const CrudCapabilities(
          showAddAction: true,
          showRowActions: false,
          duplicate: false,
          bulkSelection: true,
        ),
      );

  @override
  Widget build(BuildContext context) =>
      CrudListScreen(config: _config(initialQuery));
}

ProductsKeys _productFilterStatusKey(ProductStatusFilter status) =>
    switch (status) {
      ProductStatusFilter.all => ProductsKeys.allStatuses,
      ProductStatusFilter.draft => ProductsKeys.draft,
      ProductStatusFilter.published => ProductsKeys.published,
      ProductStatusFilter.archived => ProductsKeys.archived,
    };

String _dateLabel(DateTime? value, String unavailable) {
  if (value == null) return unavailable;
  final local = value.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day';
}
