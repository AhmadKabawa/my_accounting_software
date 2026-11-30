import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/products_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/product_card.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/product_status_badge.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/products_filter_bar.dart';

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
                ProductsFilterBar(query: state.query, cubit: cubit),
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
                      cellBuilder: (_, item) => ProductStatusBadge(item.status),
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
                  cardBuilder: (_, item) => ProductCard(item),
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
