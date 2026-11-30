import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_bulk_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/catalog/attributes/domain/entity/catalog_attribute.dart';
import 'package:accounting_software/app/features/catalog/attributes/domain/entity/attribute_list_query.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/cubit/attributes_list/attributes_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/cubit/attributes_list/attributes_list_effect.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/cubit/attribute_stats/attribute_stats_cubit.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/cubit/attribute_stats/attribute_stats_state.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/dialogs/attribute_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/widgets/attributes_filter_bar.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/sections/attribute_stats_section.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/sections/attributes_data_section.dart';
import 'package:accounting_software/app/features/catalog/presentation/routing/catalog_routes.dart';

const _labels = CrudLabels(
  edit: AttributesKeys.edit,
  duplicate: AttributesKeys.duplicate,
  activate: AttributesKeys.activate,
  deactivate: AttributesKeys.deactivate,
  deactivateConfirmationTitle: AttributesKeys.deactivate,
  deactivateConfirmationMessage: AttributesKeys.confirmDeactivate,
);

CrudListConfig<
  CatalogAttribute,
  AttributeListQuery,
  AttributesListCubit,
  AttributesListEffect
>
get attributesListConfig => CrudListConfig(
  screenId: 'catalog.attributes',
  titleKey: AttributesKeys.title,
  manageAccess: Permissions.masterData.manage,
  searchHintKey: AttributesKeys.search,
  addLabelKey: AttributesKeys.add,
  createCubit: () => sl<AttributesListCubit>(),
  rowId: (item) => item.id,
  itemLabel: (item) => item.name,
  sort: CrudSortConfig<AttributeListQuery, AttributesListCubit>(
    options: AttributesFilterBar.sortOptions,
    current: (query) => [
      for (final criterion in query.sortCriteria.criteria)
        FilterBarSort(criterion.field.name, criterion.ascending),
    ],
    tableKey: (query) => query.sortCriteria.criteria.first.field.name,
    tableAscending: (query) => query.sortCriteria.criteria.first.ascending,
    apply: (cubit, sorts) {
      if (sorts.isEmpty) return;
      cubit.setSortCriteria(
        SortCriteria.of([
          for (final sort in sorts)
            if (AttributeSortField.tryParse(sort.key) case final field?)
              SortCriterion(
                field,
                sort.ascending
                    ? SortDirection.ascending
                    : SortDirection.descending,
              ),
        ]),
      );
    },
    applyTable: (cubit, sort) {
      final field = AttributeSortField.tryParse(sort.key);
      if (field != null) {
        cubit.setSort(field: field, ascending: sort.ascending);
      }
    },
  ),
  filterControls: (slot) => AttributesFilterBar.controls(
    slot.context,
    slot.state.query,
    onStatusChanged: slot.cubit.setStatus,
    onTypeChanged: slot.cubit.setDataType,
    onFilterableChanged: slot.cubit.setFilterable,
  ),
  activeFilters: (slot) => AttributesFilterBar.activeFilters(
    slot.context,
    slot.state.query,
    onSearchChanged: slot.cubit.searchChanged,
    onStatusChanged: slot.cubit.setStatus,
    onTypeChanged: slot.cubit.setDataType,
    onFilterableChanged: slot.cubit.setFilterable,
  ),
  breadcrumb: (context) => AppBreadcrumb(
    items: [
      AppBreadcrumbItem(
        label: NavKeys.catalog,
        onTap: () => context.go(CatalogRoutes.hub.path),
      ),
      const AppBreadcrumbItem(label: AttributesKeys.title),
    ],
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  capabilities: const CrudCapabilities(duplicate: true, bulkSelection: true),
  providersWrapper: (child) => BlocProvider<AttributeStatsCubit>(
    create: (_) => sl<AttributeStatsCubit>()..load(),
    child: child,
  ),
  isMutationEffect: (effect) => effect is AttributesMutatedEffect,
  onMutated: (context) => context.read<AttributeStatsCubit>().refresh(),
  statsBuilder: (slot) => BlocBuilder<AttributeStatsCubit, AttributeStatsState>(
    builder: (context, stats) => AttributeStatsSection(
      stats: stats.stats,
      selectedFilter: slot.state.query.status,
      onStatusSelected: slot.cubit.setStatus,
      loading:
          stats.status == AttributeStatsStatus.initial ||
          stats.status == AttributeStatsStatus.loading,
      failure: stats.failure?.messageKey,
      onRetry: context.read<AttributeStatsCubit>().refresh,
    ),
  ),
  flows: CrudFlowsConfig<CatalogAttribute, AttributesListCubit>(
    showEditor: (context, {item, duplicate = false}) =>
        showAttributeEditor(context, attribute: item, duplicate: duplicate),
    onSaved: (cubit, {required isNew}) => cubit.onSaved(isNew: isNew),
    itemLabel: (item) => item.name,
    activate: (cubit, item) => cubit.activate(item.id),
    deactivate: (cubit, item) => cubit.deactivate(item.id),
    isActive: (item) => item.isActive,
    delete: (cubit, item) => cubit.delete(item),
    canDelete: (item) => item.canDelete,
    deleteDisabledReasonKey: AttributesKeys.deleteBlocked,
    hideDeleteWhenCannotDelete: false,
    labels: _labels,
  ),
  bulk: CrudBulkConfig<CatalogAttribute, AttributesListCubit>(
    activateLabelKey: AttributesKeys.bulkActivate,
    deactivateLabelKey: AttributesKeys.bulkDeactivate,
    deleteLabelKey: AttributesKeys.bulkDelete,
    deactivateTitleKey: AttributesKeys.bulkDeactivateTitle,
    deactivateMessageKey: AttributesKeys.bulkDeactivateMessage,
    deleteTitleKey: AttributesKeys.bulkDeleteTitle,
    deleteMessageKey: AttributesKeys.bulkDeleteMessage,
    activate: (cubit, items) => cubit.bulkActivate(items),
    deactivate: (cubit, items) => cubit.bulkDeactivate(items),
    delete: (cubit, items) => cubit.bulkDelete(items),
  ),
  dataSection: buildAttributesDataSection,
);
