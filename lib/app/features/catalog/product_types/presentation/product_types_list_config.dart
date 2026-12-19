import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_stats/product_type_stats_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_stats/product_type_stats_state.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_bulk_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_list_query.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/failures/product_type_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_types_list/product_types_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_types_list/product_types_list_effect.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/dialogs/product_type_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_types_data_section.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_types_filter_bar.dart';
import 'package:accounting_software/app/features/catalog/presentation/routing/catalog_routes.dart';

const _labels = CrudLabels(
  edit: ProductTypesKeys.edit,
  delete: ProductTypesKeys.delete,
  activate: ProductTypesKeys.activate,
  deactivate: ProductTypesKeys.deactivate,
  deleteConfirmationTitle: ProductTypesKeys.deleteTitle,
  deleteConfirmationMessage: ProductTypesKeys.deleteMessage,
  deactivateConfirmationTitle: ProductTypesKeys.deactivateTitle,
  deactivateConfirmationMessage: ProductTypesKeys.deactivateMessage,
);

CrudListConfig<
  ProductType,
  ProductTypeListQuery,
  ProductTypesListCubit,
  ProductTypesListEffect
>
get productTypesListConfig => CrudListConfig(
  screenId: 'catalog.product_types',
  titleKey: ProductTypesKeys.title,
  manageAccess: Permissions.masterData.manage,
  searchHintKey: ProductTypesKeys.searchHint,
  addLabelKey: ProductTypesKeys.add,
  createCubit: () => sl<ProductTypesListCubit>(),
  rowId: (item) => item.id,
  itemLabel: (item) => item.name,
  sort: CrudSortConfig<ProductTypeListQuery, ProductTypesListCubit>(
    optionsForState: (_, cubit) => ProductTypesFilterBar.sortOptions(
      usageAvailable: cubit.usageCountsAvailable,
    ),
    current: (query) => [
      for (final criterion in query.sortCriteria.criteria)
        FilterBarSort(criterion.field.name, criterion.ascending),
    ],
    tableKey: (query) => query.sortCriteria.criteria.first.field.name,
    tableAscending: (query) => query.sortCriteria.criteria.first.ascending,
    apply: (cubit, sorts) => cubit.setSortCriteria(
      SortCriteria.of(
        mapFilterBarSorts<
          ProductTypeSortField,
          SortCriterion<ProductTypeSortField>
        >(
          sorts,
          parse: ProductTypeSortField.tryParse,
          build: (field, ascending) => SortCriterion(
            field,
            ascending ? SortDirection.ascending : SortDirection.descending,
          ),
        ),
      ),
    ),
    applyTable: (cubit, sort) {
      final field = ProductTypeSortField.tryParse(sort.key);
      if (field != null) {
        cubit.setSort(field: field, ascending: sort.ascending);
      }
    },
  ),
  filterControls: (slot) => ProductTypesFilterBar.controls(
    slot.context,
    slot.state.query,
    onStatusChanged: slot.cubit.setStatus,
  ),
  activeFilters: (slot) => ProductTypesFilterBar.activeFilters(
    slot.context,
    slot.state.query,
    onSearchChanged: slot.cubit.searchChanged,
    onStatusChanged: slot.cubit.setStatus,
  ),
  breadcrumb: (context) => AppBreadcrumb(
    items: [
      AppBreadcrumbItem(
        label: NavKeys.catalog,
        onTap: () => context.go(CatalogRoutes.hub.path),
      ),
      const AppBreadcrumbItem(label: ProductTypesKeys.title),
    ],
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards, AppViewMode.grid],
  capabilities: const CrudCapabilities(duplicate: true, bulkSelection: true),
  providersWrapper: (child) => BlocProvider<ProductTypeStatsCubit>(
    create: (_) => sl<ProductTypeStatsCubit>()..load(),
    child: child,
  ),
  isMutationEffect: (effect) => effect is ProductTypesMutatedEffect,
  onMutated: (context) => context.read<ProductTypeStatsCubit>().refresh(),
  statsBuilder: (slot) =>
      BlocBuilder<ProductTypeStatsCubit, ProductTypeStatsState>(
        builder: (context, stats) => ProductTypeStatsBar(
          stats.stats,
          selectedFilter: slot.state.query.status,
          loading:
              stats is ProductTypeStatsLoading ||
              stats is ProductTypeStatsInitial,
          onFilterSelected: slot.cubit.setStatus,
        ),
      ),
  headerExtras: (slot) => slot.cubit.usageCountsAvailable
      ? const []
      : [
          AppText(
            ProductTypesKeys.usageSortUnavailable,
            type: AppTextType.bodySmall,
            color: slot.context.ui.theme.colors.onSurfaceVariant,
          ),
        ],
  flows: CrudFlowsConfig<ProductType, ProductTypesListCubit>(
    showEditor: (context, {item, duplicate = false}) async =>
        (await showProductTypeEditor(
          context,
          productType: item,
          duplicate: duplicate,
        )) !=
        null,
    onSaved: (cubit, {required isNew}) =>
        cubit.onProductTypeSaved(isNew: isNew),
    itemLabel: (item) => item.name,
    canDelete: (item) => item.canDelete,
    deleteDisabledReason: productTypeDeleteDisabledReason,
    activate: (cubit, item) => cubit.activate(item.id),
    deactivate: (cubit, item) => cubit.deactivate(item.id),
    labels: _labels,
    isActive: (item) => item.isActive,
  ),
  bulk: CrudBulkConfig<ProductType, ProductTypesListCubit>(
    activateLabelKey: ProductTypesKeys.bulkActivate,
    deactivateLabelKey: ProductTypesKeys.bulkDeactivate,
    deactivateTitleKey: ProductTypesKeys.deactivateTitle,
    deactivateMessageKey: ProductTypesKeys.deactivateMessage,
    activate: (cubit, items) => cubit.bulkActivate(items),
    deactivate: (cubit, items) => cubit.bulkDeactivate(items),
  ),
  dataSection: (data) => ProductTypesDataSection(data: data, labels: _labels),
);

ProductTypeFailureKeys? productTypeDeleteDisabledReason(ProductType item) {
  if (!item.usageKnown) return ProductTypeFailureKeys.usageUnknown;
  if (item.hasUsage) return ProductTypeFailureKeys.inUse;
  return null;
}
